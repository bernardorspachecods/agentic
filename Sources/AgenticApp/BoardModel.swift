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
    var showNewTaskPanel: @MainActor () -> Void = {}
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
        presentAddForm(.window, draft: draft)
    }

    func beginQuickAdd(choice: AddTaskChoice, repoID: String? = nil) {
        presentAddForm(.quick, choice: choice, repoID: repoID)
    }

    func beginQuickAdd(_ draft: TaskDraft) {
        presentAddForm(.quick, draft: draft)
    }

    private func presentAddForm(
        _ origin: AddPresentation.Request, draft: TaskDraft? = nil, choice: AddTaskChoice? = nil, repoID: String? = nil
    ) {
        switch addPresentation.outcome(for: origin, isStarting: isStarting) {
        case .open(let presentation):
            refreshAvailableRepos()
            addDraft = draft
            addFormRequest = choice.map { nextAddFormRequest(choice: $0, repoID: repoID) }
            addPresentation = presentation
        case .show:
            refreshAvailableRepos()
            if let draft {
                addDraft = draft
                addFormRequest = nextAddFormRequest(
                    choice: draft.choice, repoID: draft.repoID, title: draft.title, body: draft.body
                )
            } else if let choice {
                addFormRequest = nextAddFormRequest(choice: choice, repoID: repoID)
            }
        case .ignore:
            return
        }
        showNewTaskPanel()
    }

    private func nextAddFormRequest(
        choice: AddTaskChoice?, repoID: String?, title: String = "", body: String = ""
    ) -> AddFormRequest {
        addFormRequestCount += 1
        return AddFormRequest(choice: choice, repoID: repoID, serial: addFormRequestCount, title: title, body: body)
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
        if addPresentation == .quick { message = nil }
        addDraft = nil
        addFormRequest = nil
        addPresentation = .none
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
                        closeAddForm()
                    }
                } else {
                    _ = try await Task.detached {
                        try BacklogWriter.append(repoRoot: folderURL, title: clean, body: body)
                    }.value
                    rememberAdd(target, shownRemoval: nil)
                    closeAddForm()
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
