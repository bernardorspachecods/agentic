import AgenticCore
import Foundation
import Observation

/// Coordinates the board section: the task cards by status, the repository filter, the add, delete,
/// mark-done, show-window and start intents, and the one-second reload while the section is shown
/// and the app is active. Views send intents here and render what it publishes; they never read or
/// write a task file, run tmux or run AppleScript. The task files are the only state. A repo's
/// backlog is read and never written, and nothing here changes a repo, a worktree or a tmux window
/// except through the start flow in `BoardModel+Start.swift`.
@MainActor
@Observable
final class BoardModel {
    private static let pollInterval: Duration = .seconds(1)

    let reposProvider: @MainActor () -> [Repo]
    let store: TaskStore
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
    /// The open cards of each repo, read from every repo whatever the filter: the sidebar's totals. Repos with none are absent.
    private(set) var repoCounts: [String: RepoCount] = [:]
    /// The four columns, in status order, as the window shows them.
    private(set) var columns: [BoardColumnFacts] = []
    /// The line under the columns: the unreadable task files, or a failed read of the folder. Nil when there is nothing to say.
    private(set) var footer: String?
    /// The message of the last failed action, shown as an alert until it is dismissed.
    private(set) var message: String?
    /// True while the "Add To-do" sheet is shown.
    private(set) var isAddPresented = false
    /// What the open sheet starts with; nil for the board's own "+", which starts empty.
    private(set) var addDraft: TaskDraft?
    /// The stored task the user asked to delete and has not confirmed. Taken when asked, so a reload
    /// cannot change it before the alert is answered.
    private(set) var pendingDeletion: TaskCard?
    /// The to-do the Start Task sheet is open for; nil when the sheet is closed. Set and cleared by `BoardModel+Start.swift`.
    var startItem: BoardItem?
    /// True while a start runs. Set and cleared by `BoardModel+Start.swift`; a second start cannot begin meanwhile.
    var isStarting = false
    private var pollTask: Task<Void, Never>?
    /// Counts the reloads started. A reload whose result is no longer the latest is dropped.
    private var generation = 0

    /// - Parameters:
    ///   - repos: the current repository list; read at every reload, so a change in Settings shows.
    ///   - store: the task folder; the app's folder by default.
    init(repos: @escaping @MainActor () -> [Repo], store: TaskStore = TaskStore(directory: TaskStore.defaultDirectory)) {
        reposProvider = repos
        self.store = store
    }

    /// The repo a new to-do goes to when the sheet opens: the selected repo, else the first one whose folder exists.
    var defaultRepoIDForNewTask: String? {
        selectedRepoID ?? availableRepos.first?.id
    }

    /// Where the task folder is, for the footer and for the user to find it.
    var taskFolderPath: String {
        store.directory.path
    }

    // MARK: - Intents

    /// Shows the cards of one repo, or of every repo when nil. Reloads at once.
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

    /// Creates a to-do in `repoID` with `source` (`manual` by default). Closes the sheet on success; on
    /// failure the sheet stays open and the message is shown.
    func addTask(repoID: String, title: String, body: String, source: String = TaskDraft.manualSource) {
        let store = self.store
        Task {
            do {
                _ = try await Task.detached {
                    try store.create(repoID: repoID, title: title, body: body, source: source, now: Date())
                }.value
                addDraft = nil
                isAddPresented = false
            } catch {
                message = BoardMessages.message(for: error)
            }
            await reload()
        }
    }

    /// Runs one card action on its item. A to-do of either kind starts; the other actions need a stored task.
    func run(_ action: BoardCardAction, on item: BoardItem) {
        switch (action, item) {
        case (.start, _): beginStart(item)
        case (.showWindow, .task(let card)): showWindow(card)
        case (.markDone, .task(let card)): markDone(card)
        case (.delete, .task(let card)): delete(card)
        default: break
        }
    }

    /// Asks to delete a stored task. Nothing is removed until `confirmDelete()`.
    func delete(_ card: TaskCard) {
        pendingDeletion = card
    }

    /// The alert's answer "Delete": removes the task file and its prompt file, nothing else.
    func confirmDelete() {
        guard let card = pendingDeletion else { return }
        pendingDeletion = nil
        perform { store in
            try store.delete(id: card.id)
            try Self.removePrompt(of: card.id, in: store)
        }
    }

    /// The alert's answer "Cancel", or any other way of closing it: nothing changes.
    func cancelDelete() {
        pendingDeletion = nil
    }

    /// Closes the error alert.
    func dismissMessage() {
        message = nil
    }

    /// Starts the watch: reloads at once, then once per second. Called when the window appears and
    /// when the app becomes active.
    func resumeWatch() {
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

    /// Stops the watch. Called when the window disappears and when the app resigns active.
    func pauseWatch() {
        pollTask?.cancel()
        pollTask = nil
    }

    // MARK: - Actions

    /// Selects the task's window in iTerm. The pane query runs off the main actor; a task with no
    /// window, or a window that is closed, shows a message instead.
    func showWindow(_ card: TaskCard) {
        let store = self.store
        Task {
            do {
                let panes = try await Task.detached { try Self.panes(of: card, store: store) }.value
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

    /// Moves a working or to-be-merged task to Done.
    func markDone(_ card: TaskCard) {
        perform { store in
            _ = try store.update(id: card.id, now: Date()) { try $0.markDone() }
        }
    }

    /// Runs a file operation off the main actor, shows its failure, then reloads the board.
    private func perform(_ work: @escaping @Sendable (TaskStore) throws -> Void) {
        let store = self.store
        Task {
            do {
                try await Task.detached { try work(store) }.value
            } catch {
                report(BoardMessages.message(for: error))
            }
            await reload()
        }
    }

    /// Shows a message in the board's alert.
    func report(_ text: String) {
        message = text
    }

    // MARK: - Reload

    /// Reads the task folder and the backlogs of the available repos, then publishes what changed.
    /// A reload that a newer one has overtaken publishes nothing.
    func reload() async {
        generation += 1
        let current = generation
        let list = reposProvider()
        let available = list.filter(\.isAvailable)
        if let selected = selectedRepoID, !available.contains(where: { $0.id == selected }) {
            selectedRepoID = nil
        }
        let scope = selectedRepoID
        let store = self.store
        let reading = await Task.detached {
            Self.read(store: store, scope: scope, repos: available)
        }.value
        guard current == generation else { return }
        publish(reading, scope: scope, list: list, available: available)
    }

    private func publish(_ reading: BoardReading, scope: String?, list: [Repo], available: [Repo]) {
        let showRepoName = scope == nil
        let board = reading.columns.filtered(matching: query)
        let newColumns = [
            BoardColumnFacts(title: Strings.columnTodo, cards: board.todo.map { facts($0, showRepoName: showRepoName, repos: list) }),
            BoardColumnFacts(title: Strings.columnWorking, cards: board.working.map { facts($0, showRepoName: showRepoName, repos: list) }),
            BoardColumnFacts(title: Strings.columnReview, cards: board.review.map { facts($0, showRepoName: showRepoName, repos: list) }),
            BoardColumnFacts(title: Strings.columnDone, cards: board.done.map { facts($0, showRepoName: showRepoName, repos: list) }),
        ]
        let newFooter = Self.footerText(for: reading, folder: store.directory.path)
        if newColumns != columns { columns = newColumns }
        if newFooter != footer { footer = newFooter }
        if reading.counts != repoCounts { repoCounts = reading.counts }
        if list != repos { repos = list }
        if available != availableRepos { availableRepos = available }
    }

    /// Reads the tasks and the backlogs. The columns cover the scope; the counts cover every repo.
    /// Runs off the main actor; touches no state.
    nonisolated private static func read(store: TaskStore, scope: String?, repos: [Repo]) -> BoardReading {
        guard let list = try? store.list() else {
            return BoardReading(
                columns: BoardColumns.build(tasks: [], backlog: [:]), counts: [:], unreadable: [], readFailed: true
            )
        }
        var backlog: [String: [BacklogEntry]] = [:]
        for repo in repos {
            backlog[repo.id] = BacklogReader.entries(repoRoot: URL(fileURLWithPath: repo.path, isDirectory: true))
        }
        let tasks = list.tasks.filter { scope == nil || $0.repoID == scope }
        let shownBacklog = backlog.filter { scope == nil || $0.key == scope }
        return BoardReading(
            columns: BoardColumns.build(tasks: tasks, backlog: shownBacklog),
            counts: BoardCounts.perRepo(tasks: list.tasks, backlog: backlog),
            unreadable: list.unreadable,
            readFailed: false
        )
    }

    /// The task file's prompt, written by the launch and removed with the task.
    nonisolated private static func removePrompt(of id: String, in store: TaskStore) throws {
        let url = store.directory.appendingPathComponent(id + ".prompt.md")
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        try FileManager.default.removeItem(at: url)
    }

    /// The pane numbers of the task's window, nil when it has none or it is closed. Runs off the main actor.
    nonisolated private static func panes(of card: TaskCard, store: TaskStore) throws -> [Int]? {
        guard let tmux = TmuxLocator.find() else { throw LaunchFailure.tmuxNotFound }
        return try TaskLauncher(store: store, tmux: tmux).panes(of: card)
    }

    private static func footerText(for reading: BoardReading, folder: String) -> String? {
        if reading.readFailed { return Strings.taskFolderUnreadable }
        guard !reading.unreadable.isEmpty else { return nil }
        return Strings.unreadableTasks(count: reading.unreadable.count, folder: folder)
    }

    // MARK: - Card facts

    private func facts(_ item: BoardItem, showRepoName: Bool, repos: [Repo]) -> BoardCardFacts {
        switch item {
        case .task(let card):
            let started = card.status == .working || card.status == .review
            return BoardCardFacts(
                item: item,
                title: card.title,
                repoName: showRepoName ? Self.name(of: card.repoID, in: repos) : nil,
                origin: nil,
                branch: started ? card.branch : nil,
                readyNote: card.status == .review ? card.readyNote : nil,
                body: Self.preview(card.body),
                titleMatches: SearchMatches.ranges(of: query, in: card.title),
                bodyMatches: Self.preview(card.body).map { SearchMatches.ranges(of: query, in: $0) } ?? [],
                primary: Self.primaryAction(for: item),
                actions: Self.actions(for: item)
            )
        case .backlog(let repoID, let entry):
            return BoardCardFacts(
                item: item,
                title: entry.heading,
                repoName: showRepoName ? Self.name(of: repoID, in: repos) : nil,
                origin: Strings.backlogOrigin(file: entry.file),
                branch: nil,
                readyNote: nil,
                body: Self.preview(entry.body),
                titleMatches: SearchMatches.ranges(of: query, in: entry.heading),
                bodyMatches: Self.preview(entry.body).map { SearchMatches.ranges(of: query, in: $0) } ?? [],
                primary: Self.primaryAction(for: item),
                actions: Self.actions(for: item)
            )
        }
    }

    /// To-dos, stored or backlog, can be started; a stored to-do or a done task can be deleted; Working
    /// and To be merged can be shown and marked done. The context menu lists all of them.
    private static func actions(for item: BoardItem) -> [BoardCardAction] {
        switch item {
        case .backlog: return [.start]
        case .task(let card):
            switch card.status {
            case .todo: return [.start, .delete]
            case .done: return [.delete]
            case .working, .review: return [.showWindow, .markDone]
            }
        }
    }

    /// The button a card shows: Start on a to-do, Show Window on a started task, none on a done one.
    private static func primaryAction(for item: BoardItem) -> BoardCardAction? {
        switch item {
        case .backlog: return .start
        case .task(let card):
            switch card.status {
            case .todo: return .start
            case .working, .review: return .showWindow
            case .done: return nil
            }
        }
    }

    private static func name(of repoID: String, in repos: [Repo]) -> String? {
        repos.first(where: { $0.id == repoID })?.name
    }

    /// The body as the card shows it: trimmed, nil when empty.
    private static func preview(_ body: String) -> String? {
        let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

/// What one reload read, before it is turned into the facts the window shows.
private struct BoardReading: Sendable {
    let columns: BoardColumns
    let counts: [String: RepoCount]
    let unreadable: [String]
    let readFailed: Bool
}

/// One card as the board shows it. The model builds it from a `BoardItem`; the view only renders it.
struct BoardCardFacts: Equatable, Identifiable, Sendable {
    let item: BoardItem
    let title: String
    /// The repo's name, shown only while every repo is shown.
    let repoName: String?
    /// "Backlog" and the file of a backlog entry; nil for a stored task.
    let origin: String?
    /// The branch of a working or to-be-merged task, when set.
    let branch: String?
    /// The ready note of a to-be-merged task, when set.
    let readyNote: String?
    /// The first lines of the body, trimmed; nil when the body is empty.
    let body: String?
    /// Where the board's query matches in the title, for the highlight. Empty while the query is blank.
    let titleMatches: [Range<String.Index>]
    /// Where the board's query matches in the body preview, for the highlight. Empty while the query is blank.
    let bodyMatches: [Range<String.Index>]
    /// The action the card shows as a button; nil when it shows none.
    let primary: BoardCardAction?
    /// Every action the card offers, the primary one included. The context menu lists them.
    let actions: [BoardCardAction]

    var id: String { item.id }
}

/// One column of the board: its title and its cards in order.
struct BoardColumnFacts: Equatable, Sendable {
    let title: String
    let cards: [BoardCardFacts]
}

/// What a card can do. A card offers only the actions its kind allows.
enum BoardCardAction: Hashable, Sendable {
    case start
    case showWindow
    case markDone
    case delete

    var title: String {
        switch self {
        case .start: Strings.startTask
        case .showWindow: Strings.showWindow
        case .markDone: Strings.markDone
        case .delete: Strings.deleteTask
        }
    }

    var isDestructive: Bool {
        self == .delete
    }
}
