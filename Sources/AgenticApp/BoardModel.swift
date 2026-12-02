import AgenticCore
import Foundation
import Observation

@MainActor
@Observable
final class BoardModel {
    private static let pollInterval: Duration = .seconds(1)

    let reposProvider: @MainActor () -> [Repo]
    let client: BkfClient
    private(set) var repos: [Repo] = []
    private(set) var availableRepos: [Repo] = []
    private(set) var selectedRepoID: String?
    var query = "" {
        didSet { Task { await reload() } }
    }
    private(set) var repoCounts: [String: RepoCount] = [:]
    private(set) var columns: [BoardColumnFacts] = []
    private(set) var message: String?
    private(set) var addPresentation: AddPresentation = .none
    var isAddPresented: Bool { addPresentation == .sheet }
    var showNewTaskPanel: @MainActor () -> Void = {}
    private(set) var closesPanelOnDismiss = false
    private(set) var addDraft: TaskDraft?
    private(set) var addFormRequest: AddFormRequest?
    private var addFormRequestCount = 0
    var noteLinks = BoardNoteLinks()
    var openSessionInFolder: @MainActor (SessionLaunch, String) -> Task<OpenSessionResult, Never>? = { _, _ in nil }
    private(set) var pendingDeletion: BkfTask?
    var startItem: BoardItem?
    var detailItem: BoardItem?
    var isStarting = false
    private var pollTask: Task<Void, Never>?
    private var generation = 0
    var selectedCardID: String?
    var draggingID: String?
    var dragLocation: CGPoint?

    var dropFrames: [BoardDropTarget: CGRect] = [:]

    init(repos: @escaping @MainActor () -> [Repo], client: BkfClient = BkfClient()) {
        reposProvider = repos
        self.client = client
    }

    func select(repo id: String?) {
        guard id != selectedRepoID else { return }
        selectedRepoID = id
        Task { await reload() }
    }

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

    private func nextAddFormRequest(choice: AddTaskChoice, repoID: String?) -> AddFormRequest {
        addFormRequestCount += 1
        return AddFormRequest(choice: choice, repoID: repoID, serial: addFormRequestCount)
    }

    private func refreshAvailableRepos() {
        let available = reposProvider().filter(\.isAvailable)
        if available != availableRepos { availableRepos = available }
    }

    func cancelAddTask() {
        guard !isStarting else { return }
        if addPresentation.isOpen { message = nil }
        closeAddForm()
    }

    func closeAddForm() {
        if addPresentation == .panel { message = nil }
        addDraft = nil
        addFormRequest = nil
        closesPanelOnDismiss = false
        addPresentation = .none
    }

    func closeAddFormAfterLaunch() {
        if addPresentation == .panel && message != nil {
            closesPanelOnDismiss = true
            addDraft = nil
        } else {
            closeAddForm()
        }
    }

    func addTask(target: AddRepoTarget, title: String, body: String, start: BoardStartValues? = nil) {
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
        let removal = start.flatMap { selectionToRemove(description: body, removes: $0.removesSelection) }
        let shownRemoval: Bool? = start.flatMap { offersSelectionToggle ? $0.removesSelection : nil }
        let folderURL = URL(fileURLWithPath: folder, isDirectory: true)
        isStarting = options != nil
        Task {
            do {
                if let options {
                    rememberAdd(target, shownRemoval: shownRemoval)
                    let launch = StartTarget(title: clean, body: body, folder: folder)
                    if await runStart(launch, options: options), let removal { removeStartedSelection(removal) }
                } else {
                    _ = try await Task.detached {
                        try BacklogWriter.append(repoRoot: folderURL, title: clean, body: body)
                    }.value
                    rememberAdd(target, shownRemoval: nil)
                }
                closeAddFormAfterLaunch()
            } catch {
                message = BoardMessages.message(for: error)
            }
            isStarting = false
            await refreshAfterGesture()
        }
    }

    private func rememberAdd(_ target: AddRepoTarget, shownRemoval: Bool?) {
        if let listed = target.listedRepoID { BoardStartMemory.rememberAddRepo(listed) }
        if let shownRemoval { BoardStartMemory.rememberRemoveSelection(shownRemoval) }
    }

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

    func delete(_ task: BkfTask) {
        pendingDeletion = task
    }

    func confirmDelete() {
        guard let task = pendingDeletion else { return }
        pendingDeletion = nil
        perform { client in try client.delete(id: task.id) }
    }

    func cancelDelete() {
        pendingDeletion = nil
    }

    func dismissMessage() {
        message = nil
        if closesPanelOnDismiss { closeAddForm() }
    }

    var isWatching: Bool { pollTask != nil }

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

    func pauseWatch() {
        pollTask?.cancel()
        pollTask = nil
    }

    func report(_ text: String) {
        message = text
    }

    func reportBelow(_ text: String) {
        message = message.map { "\($0)\n\(text)" } ?? text
    }

    func clearMessage() {
        message = nil
    }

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

    func enterMerge(_ task: BkfTask) {
        perform { client in try client.askToMerge(id: task.id) }
    }

    func leaveMerge(_ task: BkfTask) {
        perform { client in try client.leaveMergeAndTell(id: task.id) }
    }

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

    func refreshAfterGesture() async {
        await reload()
    }

    func reload() async {
        generation += 1
        let current = generation
        let list = reposProvider()
        let available = list.filter(\.isAvailable)
        if let selected = selectedRepoID, !available.contains(where: { $0.id == selected }) {
            selectedRepoID = nil
        }
        let scope = selectedRepoID
        let reading = await Task.detached { Self.read(repos: available) }.value
        guard current == generation else { return }
        publish(reading.backlog, scope: scope, list: list, available: available)
    }

    private func publish(_ backlog: [String: [BacklogEntry]], scope: String?, list: [Repo], available: [Repo]) {
        let showRepoName = scope == nil
        let board = BoardColumns.build(tasks: [], backlog: backlog)
        let scopedBoard = scope.map { board.filtered(forRepoID: $0, in: list) } ?? board
        let shownBoard = scopedBoard.filtered(matching: query)
        let cards = shownBoard.items(in: .todo).map { item in
            facts(item, showRepoName: showRepoName, repos: list)
        }
        let newColumns = [BoardColumnFacts(kind: .todo, title: Strings.columnTitle(.todo), cards: cards)]
        let counts = BoardCounts.perRepo(columns: board)
        let newCounts = Dictionary(
            list.compactMap { repo in counts[Repo.canonicalPath(repo.path)].map { (repo.id, $0) } },
            uniquingKeysWith: { first, _ in first }
        )
        keepSelection(in: newColumns)
        if newColumns != columns { columns = newColumns }
        if newCounts != repoCounts { repoCounts = newCounts }
        if list != repos { repos = list }
        if available != availableRepos { availableRepos = available }
    }

    nonisolated private static func panes(inWindow window: String) throws -> [Int]? {
        guard let tmux = TmuxLocator.find() else { throw LaunchFailure.tmuxNotFound }
        return try? TmuxLauncher(tmux: tmux).paneNumbers(window: window)
    }

}
