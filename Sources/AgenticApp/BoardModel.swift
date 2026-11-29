import AgenticCore
import Foundation
import Observation

/// Coordinates the board section: the task cards by status, the repository filter, the add, delete,
/// merge-queue, show-window and start intents, and the one-second watch while the section is shown and the
/// window can be seen, whether or not the app is active. Views send intents here and render what it publishes.
/// Every task and merge gesture goes through the `bkf` client; the app never reads or writes the task store
/// itself. Backlog files are read each tick and edited only through the detail view. The tmux windows are read each tick, so a
/// card whose window closed leaves the board on the next tick. The start flow is in `BoardModel+Start.swift`.
@MainActor
@Observable
final class BoardModel {
    private static let pollInterval: Duration = .seconds(1)

    let reposProvider: @MainActor () -> [Repo]
    /// The `bkf` client. Every call runs through it, so a missing `bkf` is one typed error everywhere.
    let client: BkfClient
    /// The repos of the Settings list, in list order, as of the last reload. Card names come from here.
    private(set) var repos: [Repo] = []
    /// The repos whose folder exists, in list order: the rows of the board's sidebar.
    private(set) var availableRepos: [Repo] = []
    /// The repo the board shows; nil shows every repo.
    private(set) var selectedRepoID: String?
    /// The text the cards are filtered by: every word must be in a card's title or body. Blank shows every card.
    /// Its own state, so switching sections keeps it.
    var query = "" {
        didSet { Task { await reload() } }
    }
    /// The sidebar's totals by repo id across the unfiltered board. Repos with no cards are absent.
    private(set) var repoCounts: [String: RepoCount] = [:]
    /// The four columns in display order.
    private(set) var columns: [BoardColumnFacts] = []
    /// The line under the columns: a failed listing, the unreadable task files. Nil when there is nothing to say.
    private(set) var footer: String?
    /// The message of the last failed action, shown as an alert until it is dismissed.
    private(set) var message: String?
    /// Where the "Add To-do" form is shown: the main window's sheet, the floating panel, or nowhere.
    private(set) var addPresentation: AddPresentation = .none
    /// True while the "Add To-do" sheet is shown; the window's sheet binds to it.
    var isAddPresented: Bool { addPresentation == .sheet }
    /// Set when a panel's add ends with a launch message: the panel closes once it is dismissed.
    private(set) var closesPanelOnDismiss = false
    /// What the open sheet starts with; nil for the board's own "+", which starts empty.
    private(set) var addDraft: TaskDraft?
    /// The task the user asked to delete and has not confirmed. Taken when asked, so a reload cannot
    /// change it before the alert is answered.
    private(set) var pendingDeletion: BkfTask?
    /// The to-do the Start Task sheet is open for; nil when the sheet is closed. Set and cleared by `BoardModel+Start.swift`.
    var startItem: BoardItem?
    /// The card the detail view shows; nil when it is closed. Set and cleared by `BoardModel+Detail.swift`.
    var detailItem: BoardItem?
    /// True while a start runs. Set and cleared by `BoardModel+Start.swift`; a second start cannot begin meanwhile.
    var isStarting = false
    private var pollTask: Task<Void, Never>?
    /// The pane captures of the Working cards. Started and stopped with the watch; see `BoardPanePreviews.swift`.
    let panePreviews = BoardPanePreviews()
    /// Counts the reloads started. A reload whose result is no longer the latest publishes nothing.
    private var generation = 0
    /// The last listing `bkf` printed; nil until one succeeds.
    private var listing: BkfTaskListing?
    /// The message of the last listing that failed; nil when the last one worked.
    private var listingFailure: String?
    /// The merge queues `bkf merge status` printed last; nil until one succeeds.
    private var mergeStatus: BkfMergeStatus?
    /// The message of the last merge queue read that failed, as the footer shows it; nil when the last one worked.
    private var mergeFailure: String?
    /// The tmux windows that existed at the last read that worked; nil until one works.
    private var liveWindows: [LiveTmuxWindow]?
    /// The message of the last tmux windows read that failed, as the footer shows it; nil when the last one worked.
    private var windowsFailure: String?
    /// Says when the task store changed since the last listing. Read on the main actor, once per tick.
    private let watch = BkfStoreWatch()
    /// Decides whether this tick lists `bkf` again: on the first tick, after a resume and after a gesture.
    private var gate = BoardListGate()
    /// The card a click selected, nil when none. Set by `select(card:)`; cleared by Escape and when the card
    /// is no longer shown. See `BoardModel+Gestures.swift`.
    var selectedCardID: String?
    /// The card being dragged, nil when no drag runs. Set when a drag begins, cleared when it ends; the trash
    /// zone shows while it is set. See `BoardModel+Gestures.swift`.
    var draggingID: String?
    /// The pointer during a drag, in the board's coordinate space; nil until it moves.
    var dragLocation: CGPoint?

    /// Whether the last complete task listing links a backlog entry to an existing task.
    func hasTask(source: String) -> Bool {
        listing?.tasks.contains(where: { $0.source == source }) ?? false
    }

    /// The latest successfully listed task with this id, or nil when the store no longer lists it.
    func listedTask(id: String) -> BkfTask? {
        listing?.tasks.first { $0.id == id }
    }

    /// The frame of each drop target, in the board's coordinate space, as the views report them.
    var dropFrames: [BoardDropTarget: CGRect] = [:]

    /// - Parameters:
    ///   - repos: the current repository list; read at every reload, so a change in Settings shows.
    ///   - client: the `bkf` client; the one that finds `bkf` on the login `PATH` by default.
    init(repos: @escaping @MainActor () -> [Repo], client: BkfClient = BkfClient()) {
        reposProvider = repos
        self.client = client
    }

    /// The repo a new to-do goes to when the sheet opens: the selected repo, else the first one whose folder exists.
    var defaultRepoIDForNewTask: String? {
        selectedRepoID ?? availableRepos.first?.id
    }

    // MARK: - Intents

    /// Shows the cards of one repo, or of every repo when nil. Reloads at once, from the listing already read.
    func select(repo id: String?) {
        guard id != selectedRepoID else { return }
        selectedRepoID = id
        Task { await reload() }
    }

    /// Opens the "Add To-do" sheet, starting from `draft` when one is given.
    func beginAddTask(_ draft: TaskDraft? = nil) {
        refreshAvailableRepos()
        addDraft = draft
        addPresentation = .sheet
    }

    /// Opens the "Add To-do" form, empty, in the floating panel ("New Task…").
    func beginAddTaskInPanel() {
        refreshAvailableRepos()
        addDraft = nil
        addPresentation = .panel
    }

    /// Re-reads the available repos from the Settings list, without a reload, so a form opened before the
    /// Board was ever shown still lists them. `selectedRepoID` is kept.
    private func refreshAvailableRepos() {
        let available = reposProvider().filter(\.isAvailable)
        if available != availableRepos { availableRepos = available }
    }

    /// Closes the "Add To-do" form, sheet or panel, without adding anything. Not while a start runs.
    func cancelAddTask() {
        guard !isStarting else { return }
        closeAddForm()
    }

    /// Closes whichever form is open. A panel's message closes with it, since only the panel showed it.
    private func closeAddForm() {
        if addPresentation == .panel { message = nil }
        addDraft = nil
        closesPanelOnDismiss = false
        addPresentation = .none
    }

    /// Creates a to-do in the repo `repoID` through `bkf task new`, with `source` (`manual` by default), titled by
    /// `addedTitle`. Closes the form on success; on failure it stays open with the message. With `start`, the to-do
    /// is launched with those values (`runStart`) and the form stays open, its controls disabled, until the start
    /// ends. Values that cannot start create nothing. A failed launch shows the message; the to-do stays in "To-do".
    func addTask(
        repoID: String, title: String, body: String, source: String = TaskDraft.manualSource, start: BoardStartValues? = nil
    ) {
        guard !isStarting else { return }
        guard let clean = Self.addedTitle(typed: title, body: body, start: start) else {
            message = Strings.blankTaskTitle
            return
        }
        guard let folder = reposProvider().first(where: { $0.id == repoID })?.path else {
            message = Strings.unknownRepo
            return
        }
        let options: TaskLaunchOptions?
        if let start {
            guard let launch = try? start.launchOptions() else { return }
            options = launch
        } else {
            options = nil
        }
        let client = self.client
        isStarting = options != nil
        Task {
            do {
                let task = try await Task.detached {
                    try client.create(repoPath: folder, title: clean, body: body, source: source, kind: .task)
                }.value
                if let options { await runStart(.task(task), options: options) }
                // A panel whose launch failed stays open with its message until the OK (`dismissMessage`).
                if addPresentation == .panel && message != nil { closesPanelOnDismiss = true; addDraft = nil } else { closeAddForm() }
            } catch {
                message = BoardMessages.message(for: error)
            }
            isStarting = false
            await refreshAfterGesture()
        }
    }

    /// Runs one card action on its item. A to-do of either kind starts; the other actions need a stored task.
    func run(_ action: BoardAction, on item: BoardItem) {
        switch (action, item) {
        case (.start, _): beginStart(item)
        case (.showWindow, .task(let task)): showWindow(task)
        case (.enterMerge, .task(let task)): enterMerge(task)
        case (.leaveMerge, .task(let task)): leaveMerge(task)
        case (.delete, .task(let task)): delete(task)
        default: break
        }
    }

    /// Asks to delete a stored task. Nothing is removed until `confirmDelete()`.
    func delete(_ task: BkfTask) {
        pendingDeletion = task
    }

    /// The alert's answer "Delete": `bkf task delete` removes the task.
    func confirmDelete() {
        guard let task = pendingDeletion else { return }
        pendingDeletion = nil
        perform { client in try client.delete(id: task.id) }
    }

    /// The alert's answer "Cancel", or any other way of closing it: nothing changes.
    func cancelDelete() {
        pendingDeletion = nil
    }

    /// Closes the error alert. A panel whose add is finished closes too.
    func dismissMessage() {
        message = nil
        if closesPanelOnDismiss { closeAddForm() }
    }

    /// True while the watch runs.
    var isWatching: Bool { pollTask != nil }

    /// Starts the watch: lists at once, then checks once per second. Called when the window appears, when
    /// the app becomes active and when the window is seen again.
    func resumeWatch() {
        gate.force()
        Task { await reload() }
        panePreviews.resume { [weak self] in self?.workingTasks ?? [] }
        guard pollTask == nil else { return }
        pollTask = Task { [weak self] in
            while true {
                try? await Task.sleep(for: Self.pollInterval)
                guard !Task.isCancelled, let self else { return }
                await self.reload()
            }
        }
    }

    /// Stops the watch. Called when the section or the window disappears, when the app is hidden and when
    /// no window of the app can be seen.
    func pauseWatch() {
        pollTask?.cancel()
        pollTask = nil
        panePreviews.pause()
    }

    /// Shows a message in the board's alert.
    func report(_ text: String) {
        message = text
    }

    // MARK: - Actions

    /// Selects the task's window in iTerm. The pane query runs off the main actor; a task with no
    /// window, or a window that is closed, shows a message instead.
    func showWindow(_ task: BkfTask) {
        guard let window = BoardActions.windowID(for: task) else {
            message = Strings.taskWindowClosed
            return
        }
        Task {
            do {
                let panes = try await Task.detached { try Self.panes(inWindow: window) }.value
                guard let panes, !panes.isEmpty else {
                    message = Strings.taskWindowClosed
                    return
                }
                try AppleScriptRunner.run(ITermWindowScripts.selectTabShowingTmuxPanes(panes))
            } catch {
                message = BoardMessages.message(for: error)
            }
        }
    }

    /// Moves a card into To be merged: `bkf merge enter`, then the owner's message is typed into the task's window
    /// (`BkfClient.enterMergeAndTell`). When the typing fails, the task is already queued and the alert shows that failure.
    func enterMerge(_ task: BkfTask) {
        perform { client in try client.enterMergeAndTell(id: task.id) }
    }

    /// Takes a task out of To be merged: `bkf merge leave`, then the owner's message is typed into its window
    /// (`BkfClient.leaveMergeAndTell`). When the typing fails, the task has left the queue and the alert shows that failure.
    func leaveMerge(_ task: BkfTask) {
        perform { client in try client.leaveMergeAndTell(id: task.id) }
    }

    /// Runs one `bkf` gesture off the main actor, shows its failure, then lists again.
    private func perform(_ work: @escaping @Sendable (BkfClient) throws -> Void) {
        let client = self.client
        Task {
            do {
                try await Task.detached { try work(client) }.value
            } catch {
                report(BoardMessages.message(for: error))
            }
            await refreshAfterGesture()
        }
    }

    /// After a gesture the next reload lists, so the change shows at once.
    func refreshAfterGesture() async {
        gate.force()
        await reload()
    }

    // MARK: - Reload

    /// Lists `bkf` when the gate says so, reads the backlogs of the available repos, then publishes what
    /// changed. A listing is kept even when its reload is overtaken, so no change is lost; only the
    /// publishing is skipped for an overtaken reload.
    func reload() async {
        generation += 1
        let current = generation
        let list = reposProvider()
        let available = list.filter(\.isAvailable)
        if let selected = selectedRepoID, !available.contains(where: { $0.id == selected }) {
            selectedRepoID = nil
        }
        let scope = selectedRepoID
        let listNow = gate.shouldList { self.watch.changed() }
        let client = self.client
        let watch = self.watch
        let known = listing?.tasks ?? []
        let reading = await Task.detached {
            Self.read(client: client, watch: watch, listNow: listNow, repos: available, known: known)
        }.value
        apply(reading)
        guard current == generation else { return }
        publish(reading.backlog, scope: scope, list: list, available: available)
    }

    /// Keeps what a read said: the new listing, the merge queues and the windows, or the failure to show.
    /// A read that failed keeps the last one that worked.
    private func apply(_ reading: BoardReading) {
        switch reading.listing {
        case .skipped: break
        case .read(let fresh):
            listing = fresh
            listingFailure = nil
            if case .task(let task) = detailItem,
               let updated = fresh.tasks.first(where: { $0.id == task.id }) {
                detailItem = .task(updated)
            }
        case .failed(let text):
            listingFailure = text
        }
        switch reading.merge {
        case .skipped: break
        case .read(let status):
            mergeStatus = status
            mergeFailure = nil
        case .failed(let text):
            mergeFailure = Strings.mergeQueueUnreadable(text)
        }
        switch reading.windows {
        case .skipped: break
        case .read(let windows):
            liveWindows = windows
            windowsFailure = nil
        case .failed(let text):
            windowsFailure = Strings.windowsUnreadable(text)
        }
    }

    private func publish(_ backlog: [String: [BacklogEntry]], scope: String?, list: [Repo], available: [Repo]) {
        let showRepoName = scope == nil
        // A task whose window is gone is not a card: the listing is filtered by the windows that exist now.
        let tasks = BoardLiveTasks.listed(listing?.tasks ?? [], windows: liveWindows ?? [])
        let board = BoardColumns.build(tasks: tasks, backlog: backlog)
        let scopedBoard = scope.map { board.filtered(forRepoID: $0, in: list) } ?? board
        let shownBoard = scopedBoard.filtered(matching: query)
        let cardFacts = { (item: BoardItem, column: BoardColumnKind) in
            self.facts(
                item, column: column, showRepoName: showRepoName, repos: list, tasks: tasks,
                mergeStatus: self.mergeStatus
            )
        }
        let newColumns = BoardColumnKind.allCases.map { kind in
            BoardColumnFacts(kind: kind, title: Strings.columnTitle(kind), cards: shownBoard.items(in: kind).map { cardFacts($0, kind) })
        }
        let counts = BoardCounts.perRepo(columns: board)
        let newCounts = Dictionary(
            list.compactMap { repo in counts[Repo.canonicalPath(repo.path)].map { (repo.id, $0) } },
            uniquingKeysWith: { first, _ in first }
        )
        // A merge queue that cannot be read matters only while a card of To be merged is shown.
        let queueFailure = board.toMerge.isEmpty ? nil : mergeFailure
        let failure = listingFailure ?? windowsFailure ?? queueFailure
        let newFooter = Self.footerText(failure: failure, unreadable: listing?.unreadable ?? [], folder: listing?.store ?? "")
        keepSelection(in: newColumns)
        if newColumns != columns { columns = newColumns }
        if newFooter != footer { footer = newFooter }
        if newCounts != repoCounts { repoCounts = newCounts }
        if list != repos { repos = list }
        if available != availableRepos { availableRepos = available }
    }

    /// Reads what the tick needs, off the main actor, and touches no state of the model. The listing, and the merge
    /// queue when a to-merge task is listed, are read only when `listNow` says so. The tmux windows are read on
    /// every tick, because a closed window changes no file of the store; the read is skipped when no listed task
    /// records a window. The backlogs of the available repos are read each tick.
    nonisolated private static func read(
        client: BkfClient, watch: BkfStoreWatch,
        listNow: Bool, repos: [Repo], known: [BkfTask]
    ) -> BoardReading {
        let listing: ReadOutcome<BkfTaskListing> = listNow ? fetchListing(client: client, watch: watch) : .skipped
        var tasks = known
        if case .read(let fresh) = listing { tasks = fresh.tasks }
        var merge: ReadOutcome<BkfMergeStatus> = .skipped
        if listNow, tasks.contains(where: { $0.status == .toMerge }) {
            merge = fetchMergeStatus(client: client)
        }
        var backlog: [String: [BacklogEntry]] = [:]
        for repo in repos {
            backlog[Repo.canonicalPath(repo.path)] = BacklogReader.entries(repoRoot: URL(fileURLWithPath: repo.path, isDirectory: true))
        }
        return BoardReading(
            listing: listing, merge: merge, windows: readWindows(tasks), backlog: backlog
        )
    }

    /// One `bkf task list`. A success moves the store watch to the listing's generation.
    nonisolated private static func fetchListing(client: BkfClient, watch: BkfStoreWatch) -> ReadOutcome<BkfTaskListing> {
        do {
            let fresh = try client.list()
            watch.observe(fresh)
            return .read(fresh)
        } catch {
            return .failed(BoardMessages.message(for: error))
        }
    }

    /// One `bkf merge status`, read only.
    nonisolated private static func fetchMergeStatus(client: BkfClient) -> ReadOutcome<BkfMergeStatus> {
        do {
            return .read(try client.mergeStatus())
        } catch {
            return .failed(BoardMessages.message(for: error))
        }
    }

    /// The tmux windows the window rule needs now (`BoardLiveTasks.currentWindows`).
    nonisolated private static func readWindows(_ tasks: [BkfTask]) -> ReadOutcome<[LiveTmuxWindow]> {
        do {
            return .read(try BoardLiveTasks.currentWindows(for: tasks, tmux: TmuxLocator.find()))
        } catch {
            return .failed(BoardMessages.message(for: error))
        }
    }

    /// The pane numbers of the task's window, nil when it is closed. Runs off the main actor.
    nonisolated private static func panes(inWindow window: String) throws -> [Int]? {
        guard let tmux = TmuxLocator.find() else { throw LaunchFailure.tmuxNotFound }
        return try? TmuxLauncher(tmux: tmux).paneNumbers(window: window)
    }

    private static func footerText(failure: String?, unreadable: [String], folder: String) -> String? {
        if let failure { return failure }
        guard !unreadable.isEmpty else { return nil }
        return Strings.unreadableTasks(count: unreadable.count, folder: folder)
    }

}

/// What one reload read off the main actor, before it is turned into the facts the window shows.
private struct BoardReading: Sendable {
    let listing: ReadOutcome<BkfTaskListing>
    let merge: ReadOutcome<BkfMergeStatus>
    let windows: ReadOutcome<[LiveTmuxWindow]>
    /// The backlog entries of each available repo, keyed by `Repo.canonicalPath` of its folder.
    let backlog: [String: [BacklogEntry]]
}

/// The outcome of one read a reload asked for: `skipped` when it was not asked, or `failed` with the message to show.
private enum ReadOutcome<Value: Sendable>: Sendable {
    case skipped
    case read(Value)
    case failed(String)
}
