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
    private(set) var repoCounts: [String: Int] = [:]
    private(set) var cards: [BoardCardFacts] = []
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
    var startItem: BoardItem?
    var detailItem: BoardItem?
    var isStarting = false
    private var pollTask: Task<Void, Never>?
    private var generation = 0
    var selectedCardID: String?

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
        let removal = start.flatMap { selectionToRemove(removes: $0.removesSelection) }
        let shownRemoval: Bool? = start.flatMap { offersSelectionToggle ? $0.removesSelection : nil }
        let folderURL = URL(fileURLWithPath: folder, isDirectory: true)
        isStarting = options != nil
        Task {
            do {
                if let options {
                    rememberAdd(target, shownRemoval: shownRemoval)
                    let launch = StartTarget(name: clean, heading: nil, body: body, folder: folder)
                    if await runStart(launch, options: options) {
                        if let removal { removeStartedSelection(removal) }
                        closeAddFormAfterLaunch()
                    }
                } else {
                    _ = try await Task.detached {
                        try BacklogWriter.append(repoRoot: folderURL, title: clean, body: body)
                    }.value
                    rememberAdd(target, shownRemoval: nil)
                    closeAddFormAfterLaunch()
                }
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
        let backlog = await Task.detached { Self.readBacklogs(of: available) }.value
        guard current == generation else { return }
        publish(backlog, scope: scope, list: list, available: available)
    }

    private func publish(_ backlog: [String: [BacklogEntry]], scope: String?, list: [Repo], available: [Repo]) {
        let all = BoardItems.build(backlog: backlog)
        let scoped = scope.map { BoardItems.inRepo($0, of: all, repos: list) } ?? all
        let newCards = BoardItems.matching(query, in: scoped).map { item in
            facts(item, showRepoName: scope == nil, repos: list)
        }
        let counts = BoardItems.countByFolder(all)
        let newCounts = Dictionary(
            list.compactMap { repo in counts[Repo.canonicalPath(repo.path)].map { (repo.id, $0) } },
            uniquingKeysWith: { first, _ in first }
        )
        keepSelection(in: newCards)
        if newCards != cards { cards = newCards }
        if newCounts != repoCounts { repoCounts = newCounts }
        if list != repos { repos = list }
        if available != availableRepos { availableRepos = available }
    }

    nonisolated private static func readBacklogs(of repos: [Repo]) -> [String: [BacklogEntry]] {
        var backlog: [String: [BacklogEntry]] = [:]
        for repo in repos {
            backlog[Repo.canonicalPath(repo.path)] = BacklogReader.entries(repoRoot: URL(fileURLWithPath: repo.path, isDirectory: true))
        }
        return backlog
    }
}
