import AgenticCore
import Foundation
import Observation

/// Coordinates the board section: the task cards by status, the repository filter, the add, delete,
/// mark-done, show-window and start intents, and the one-second watch while the section is shown and the
/// window can be seen, whether or not the app is active. Views send intents here and render what it publishes. Every task and session gesture
/// goes through the `bkf` client; the app never reads or writes the task store itself. The backlog files
/// are read each tick and never written. The start flow is in `BoardModel+Start.swift`.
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
    /// The open cards of each repo id, read from every repo whatever the filter: the sidebar's totals. Repos with none are absent.
    private(set) var repoCounts: [String: RepoCount] = [:]
    /// The five columns, in status order, as the window shows them.
    private(set) var columns: [BoardColumnFacts] = []
    /// The line under the columns: a failed listing, the unreadable task files. Nil when there is nothing to say.
    private(set) var footer: String?
    /// The message of the last failed action, shown as an alert until it is dismissed.
    private(set) var message: String?
    /// True while the "Add To-do" sheet is shown.
    private(set) var isAddPresented = false
    /// What the open sheet starts with; nil for the board's own "+", which starts empty.
    private(set) var addDraft: TaskDraft?
    /// The task the user asked to delete and has not confirmed. Taken when asked, so a reload cannot
    /// change it before the alert is answered.
    private(set) var pendingDeletion: BkfTask?
    /// The to-do the Start Task sheet is open for; nil when the sheet is closed. Set and cleared by `BoardModel+Start.swift`.
    var startItem: BoardItem?
    /// True while a start runs. Set and cleared by `BoardModel+Start.swift`; a second start cannot begin meanwhile.
    var isStarting = false
    private var pollTask: Task<Void, Never>?
    /// Counts the reloads started. A reload whose result is no longer the latest publishes nothing.
    private var generation = 0
    /// The last listing `bkf` printed; nil until one succeeds.
    private var listing: BkfTaskListing?
    /// The message of the last listing that failed; nil when the last one worked.
    private var listingFailure: String?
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
        addDraft = draft
        isAddPresented = true
    }

    /// Closes the "Add To-do" sheet without adding anything.
    func cancelAddTask() {
        addDraft = nil
        isAddPresented = false
    }

    /// Add is enabled only when the title is not blank and a repo is chosen.
    func canAddTask(title: String, repoID: String?) -> Bool {
        repoID != nil && (try? TaskTitle.clean(title)) != nil
    }

    /// Creates a to-do in the repo `repoID` through `bkf task new`, with `source` (`manual` by default).
    /// Closes the sheet on success; on failure the sheet stays open and the message is shown.
    func addTask(repoID: String, title: String, body: String, source: String = TaskDraft.manualSource) {
        guard let clean = try? TaskTitle.clean(title) else {
            message = Strings.blankTaskTitle
            return
        }
        guard let folder = reposProvider().first(where: { $0.id == repoID })?.path else {
            message = Strings.unknownRepo
            return
        }
        let client = self.client
        Task {
            do {
                _ = try await Task.detached {
                    try client.create(repoPath: folder, title: clean, body: body, source: source, kind: .task)
                }.value
                addDraft = nil
                isAddPresented = false
            } catch {
                message = BoardMessages.message(for: error)
            }
            await refreshAfterGesture()
        }
    }

    /// Runs one card action on its item. A to-do of either kind starts; the other actions need a stored task.
    func run(_ action: BoardAction, on item: BoardItem) {
        switch (action, item) {
        case (.start, _): beginStart(item)
        case (.showWindow, .task(let task)): showWindow(task)
        case (.markDone, .task(let task)): markDone(task)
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

    /// Closes the error alert.
    func dismissMessage() {
        message = nil
    }

    /// True while the watch runs.
    var isWatching: Bool { pollTask != nil }

    /// Starts the watch: lists at once, then checks once per second. Called when the window appears, when
    /// the app becomes active and when the window is seen again.
    func resumeWatch() {
        gate.force()
        Task { await reload() }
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
    }

    /// Shows a message in the board's alert.
    func report(_ text: String) {
        message = text
    }

    // MARK: - Actions

    /// Selects the task's window in iTerm. The pane query runs off the main actor; a task with no
    /// window, or a window that is closed, shows a message instead.
    func showWindow(_ task: BkfTask) {
        guard let window = task.session?.tmuxWindow, !window.isEmpty else {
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

    /// Marks a working, to-be-merged or failed task done through `bkf task done`.
    func markDone(_ task: BkfTask) {
        perform { client in try client.markDone(id: task.id) }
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
        let reading = await Task.detached {
            Self.read(client: client, watch: watch, listNow: listNow, repos: available)
        }.value
        apply(reading.fetch)
        guard current == generation else { return }
        publish(reading.backlog, scope: scope, list: list, available: available)
    }

    /// Keeps what a listing said: the new tasks, or the failure to show.
    private func apply(_ fetch: ListingFetch) {
        switch fetch {
        case .skipped: break
        case .listed(let fresh):
            listing = fresh
            listingFailure = nil
        case .failed(let text):
            listingFailure = text
        }
    }

    private func publish(_ backlog: [String: [BacklogEntry]], scope: String?, list: [Repo], available: [Repo]) {
        let showRepoName = scope == nil
        let tasks = listing?.tasks ?? []
        let shownTasks = tasks.filter { scope == nil || BoardRepoPath.repoID(for: $0.repo, in: list) == scope }
        var scopeFolder: String?
        if let scope, let repo = list.first(where: { $0.id == scope }) {
            scopeFolder = Repo.canonicalPath(repo.path)
        }
        let shownBacklog = scopeFolder.map { folder in backlog.filter { $0.key == folder } } ?? backlog
        let board = BoardColumns.build(tasks: shownTasks, backlog: shownBacklog).filtered(matching: query)
        let newColumns = [
            BoardColumnFacts(kind: .todo, title: Strings.columnTodo, cards: board.todo.map { facts($0, showRepoName: showRepoName, repos: list, tasks: tasks) }),
            BoardColumnFacts(kind: .working, title: Strings.columnWorking, cards: board.working.map { facts($0, showRepoName: showRepoName, repos: list, tasks: tasks) }),
            BoardColumnFacts(kind: .review, title: Strings.columnReview, cards: board.review.map { facts($0, showRepoName: showRepoName, repos: list, tasks: tasks) }),
            BoardColumnFacts(kind: .failed, title: Strings.columnFailed, cards: board.failed.map { facts($0, showRepoName: showRepoName, repos: list, tasks: tasks) }),
            BoardColumnFacts(kind: .done, title: Strings.columnDone, cards: board.done.map { facts($0, showRepoName: showRepoName, repos: list, tasks: tasks) }),
        ]
        let counts = BoardCounts.perRepo(tasks: tasks, backlog: backlog)
        let newCounts = Dictionary(
            list.compactMap { repo in counts[Repo.canonicalPath(repo.path)].map { (repo.id, $0) } },
            uniquingKeysWith: { first, _ in first }
        )
        let newFooter = Self.footerText(failure: listingFailure, unreadable: listing?.unreadable ?? [], folder: listing?.store ?? "")
        keepSelection(in: newColumns)
        if newColumns != columns { columns = newColumns }
        if newFooter != footer { footer = newFooter }
        if newCounts != repoCounts { repoCounts = newCounts }
        if list != repos { repos = list }
        if available != availableRepos { availableRepos = available }
    }

    /// Reads the listing (when asked) and the backlogs of the available repos. Runs off the main actor;
    /// touches no state of the model.
    nonisolated private static func read(client: BkfClient, watch: BkfStoreWatch, listNow: Bool, repos: [Repo]) -> BoardReading {
        let fetch: ListingFetch = listNow ? fetchListing(client: client, watch: watch) : .skipped
        var backlog: [String: [BacklogEntry]] = [:]
        for repo in repos {
            backlog[Repo.canonicalPath(repo.path)] = BacklogReader.entries(repoRoot: URL(fileURLWithPath: repo.path, isDirectory: true))
        }
        return BoardReading(fetch: fetch, backlog: backlog)
    }

    /// One `bkf task list`. A success moves the store watch to the listing's generation.
    nonisolated private static func fetchListing(client: BkfClient, watch: BkfStoreWatch) -> ListingFetch {
        do {
            let fresh = try client.list()
            watch.observe(fresh)
            return .listed(fresh)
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

    // MARK: - Card facts

    private func facts(_ item: BoardItem, showRepoName: Bool, repos: [Repo], tasks: [BkfTask]) -> BoardCardFacts {
        let preview = Self.preview(item.body)
        var origin: String?
        var branch: String?
        var details: BoardCardDetails?
        if case .backlog(_, let entry) = item {
            origin = Strings.backlogOrigin(file: entry.file)
        }
        if case .task(let task) = item {
            branch = task.status == .todo || task.status == .done ? nil : task.worktree?.branch
            details = BoardCardDetails.build(for: task, in: tasks)
        }
        return BoardCardFacts(
            item: item,
            title: item.title,
            repoName: showRepoName ? BoardRepoPath.label(for: item.repoPath, in: repos) : nil,
            origin: origin,
            branch: branch,
            details: details,
            body: preview,
            titleMatches: SearchMatches.ranges(of: query, in: item.title),
            bodyMatches: preview.map { SearchMatches.ranges(of: query, in: $0) } ?? [],
            primary: BoardActions.primary(for: item),
            actions: BoardActions.all(for: item)
        )
    }

    /// The body as the card shows it: trimmed, nil when empty.
    private static func preview(_ body: String) -> String? {
        let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

/// What one reload read off the main actor, before it is turned into the facts the window shows.
private struct BoardReading: Sendable {
    let fetch: ListingFetch
    /// The backlog entries of each available repo, keyed by `Repo.canonicalPath` of its folder.
    let backlog: [String: [BacklogEntry]]
}

/// The outcome of one listing a reload asked for, or `skipped` when the watch said nothing changed.
private enum ListingFetch: Sendable {
    case skipped
    case listed(BkfTaskListing)
    case failed(String)
}
