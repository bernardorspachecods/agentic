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
    /// The message of the last failed action, shown until it is dismissed: as the window's alert, or inside an open form.
    private(set) var message: String?
    /// Where the "New To-do" form is shown: the main window's sheet, the floating panel, or nowhere.
    private(set) var addPresentation: AddPresentation = .none
    /// True while the "New To-do" sheet is shown; the window's sheet binds to it.
    var isAddPresented: Bool { addPresentation == .sheet }
    /// Shows the New To-do panel, or brings the open one forward. The app wires it to `NewTaskPanelController`.
    var showNewTaskPanel: @MainActor () -> Void = {}
    /// Set when a panel's add ends with a launch message: the panel closes once it is dismissed.
    private(set) var closesPanelOnDismiss = false
    /// What the open sheet starts with; nil for the board's own "+", which starts empty.
    private(set) var addDraft: TaskDraft?
    /// The last panel request that changes the form's choice or repo, pending for the form that shows it; nil when none.
    /// The form applies it when it opens and when it changes, and `closeAddForm` clears it.
    private(set) var addFormRequest: AddFormRequest?
    /// Counts the requests made, so each one has its own serial.
    private var addFormRequestCount = 0
    /// What the board asks the notes side for (removing a started selection, making a note); the app sets it.
    var noteLinks = BoardNoteLinks()
    /// Opens `SessionLaunch` in a folder, as the menu bar panel's Open Claude does; the app sets it to `ReposModel`.
    /// Nil when a launch already runs. The board does not know the repos list.
    var openSessionInFolder: @MainActor (SessionLaunch, String) -> Task<OpenSessionResult, Never>? = { _, _ in nil }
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

    // MARK: - Intents

    /// Shows the cards of one repo, or of every repo when nil. Reloads at once, from the listing already read.
    func select(repo id: String?) {
        guard id != selectedRepoID else { return }
        selectedRepoID = id
        Task { await reload() }
    }

    /// Opens the "New To-do" sheet, starting from `draft` when one is given. An open panel is brought forward instead, with
    /// its form and text as they are, and the draft is dropped. Nothing happens while the sheet is open or a start runs.
    func beginAddTask(_ draft: TaskDraft? = nil) {
        switch addPresentation.outcome(for: .sheet, isStarting: isStarting) {
        case .openSheet:
            refreshAvailableRepos()
            addDraft = draft
            addPresentation = .sheet
        case .showPanel:
            showNewTaskPanel()
        case .openPanel, .ignore:
            break
        }
    }

    /// Opens the "New To-do" form in the floating panel on `choice` and, with `repoID`, on that listed repo (an
    /// `AddFormRequest`), or brings the open one forward: an open form switches to them and keeps its typed text, as
    /// `beginAddTask` brings its form forward. Nothing happens while the sheet is open or a start runs.
    func beginAddTaskInPanel(choice: AddTaskChoice, repoID: String? = nil) {
        switch addPresentation.outcome(for: .panel, isStarting: isStarting) {
        case .openPanel:
            refreshAvailableRepos()
            addDraft = nil
            addFormRequest = nextAddFormRequest(choice: choice, repoID: repoID)
            addPresentation = .panel
            showNewTaskPanel()
        case .showPanel:
            refreshAvailableRepos()
            addFormRequest = nextAddFormRequest(choice: choice, repoID: repoID)
            showNewTaskPanel()
        case .openSheet, .ignore:
            break
        }
    }

    /// A request with its own serial, so a request that repeats is still new to the form that shows it.
    private func nextAddFormRequest(choice: AddTaskChoice, repoID: String?) -> AddFormRequest {
        addFormRequestCount += 1
        return AddFormRequest(choice: choice, repoID: repoID, serial: addFormRequestCount)
    }

    /// Re-reads the available repos from the Settings list, without a reload, so a form opened before the
    /// Board was ever shown still lists them. `selectedRepoID` is kept.
    private func refreshAvailableRepos() {
        let available = reposProvider().filter(\.isAvailable)
        if available != availableRepos { availableRepos = available }
    }

    /// Closes the "New To-do" form, sheet or panel, without adding anything. Not while a start runs.
    func cancelAddTask() {
        guard !isStarting else { return }
        // A message the form was showing goes with it, so it does not come back as the window's alert.
        if addPresentation.isOpen { message = nil }
        closeAddForm()
    }

    /// Closes whichever form is open. A panel's message closes with it, since only the panel showed it.
    func closeAddForm() {
        if addPresentation == .panel { message = nil }
        addDraft = nil
        addFormRequest = nil
        closesPanelOnDismiss = false
        addPresentation = .none
    }

    /// Ends the form after a launch that left a message: a panel keeps it until its OK (`dismissMessage`), which closes
    /// the panel; any other form closes now, and its message is then the window's alert.
    func closeAddFormAfterLaunch() {
        if addPresentation == .panel && message != nil {
            closesPanelOnDismiss = true
            addDraft = nil
        } else {
            closeAddForm()
        }
    }

    /// Creates a to-do in `target` (a listed repo, or a folder outside the list for Task only) through `bkf task new`,
    /// with `source` (`manual` by default), titled by `addedTitle`. Closes the form on success; on failure it stays open
    /// with the message. With `start`, the folder must still exist (else nothing is created), and the to-do is launched
    /// with those values (`runStart`) and the form stays open, its controls disabled, until the start ends. Values that
    /// cannot start create nothing. A failed launch shows the message; the to-do stays in "To-do".
    func addTask(
        target: AddRepoTarget, title: String, body: String, source: String = TaskDraft.manualSource, start: BoardStartValues? = nil
    ) {
        guard !isStarting, target.isAllowed(for: start == nil ? .add : .start) else { return }
        guard let clean = Self.addedTitle(typed: title, body: body, start: start) else {
            message = Strings.blankTaskTitle
            return
        }
        guard let folder = folderPath(for: target) else {
            message = Strings.unknownRepo
            return
        }
        do {
            if start != nil { try Self.requireFolder(folder) }
        } catch {
            message = BoardMessages.message(for: error)
            return
        }
        let options: TaskLaunchOptions?
        if let start {
            guard let launch = try? start.launchOptions() else { return }
            options = launch
        } else {
            options = nil
        }
        // Read before the Task, from the draft the form was opened with, never after the await: the selection that leaves
        // the note, and the toggle's value when the toggle was shown (nil otherwise, so nothing is remembered).
        let removal = start.flatMap { selectionToRemove(description: body, removes: $0.removesSelection) }
        let shownRemoval: Bool? = start.flatMap { offersSelectionToggle ? $0.removesSelection : nil }
        let client = self.client
        isStarting = options != nil
        Task {
            do {
                let task = try await Task.detached {
                    try client.create(repoPath: folder, title: clean, body: body, source: source, kind: .task)
                }.value
                // Only a listed repo is remembered; a start in a folder outside the list leaves it as it was.
                if let listed = target.listedRepoID { BoardStartMemory.rememberAddRepo(listed) }
                if let shownRemoval { BoardStartMemory.rememberRemoveSelection(shownRemoval) }
                if let options, await runStart(.task(task), options: options), let removal { removeStartedSelection(removal) }
                // A panel whose launch failed stays open with its message until the OK (`dismissMessage`).
                closeAddFormAfterLaunch()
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

    /// Shows a message: the window's alert, or the open form's own message when a form is open.
    func report(_ text: String) {
        message = text
    }

    /// Adds a line below the message already shown, so a start's problem and the selection's are both seen.
    func reportBelow(_ text: String) {
        message = message.map { "\($0)\n\(text)" } ?? text
    }

    /// Clears the message a sheet was showing when it closes without its OK (Cancel, Escape, Close).
    func clearMessage() {
        message = nil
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

    /// Asks the task's session to merge its work (`BkfClient.askToMerge`). The card stays where it is until the
    /// session runs `bkf merge enter` and the next listing shows it in To be merged.
    func enterMerge(_ task: BkfTask) {
        perform { client in try client.askToMerge(id: task.id) }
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
