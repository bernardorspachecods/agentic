import AgenticCore
import Foundation
import Observation

@MainActor
@Observable
final class BoardModel {
    let reposProvider: @MainActor () -> [Repo]
    let client: BkfClient
    private(set) var availableRepos: [Repo] = []
    private(set) var message: String?
    private(set) var addPresentation: AddPresentation = .none
    var showNewTaskPanel: @MainActor () -> Void = {}
    private(set) var addDraft: TaskDraft?
    private(set) var addFormRequest: AddFormRequest?
    private var addFormRequestCount = 0
    var noteLinks = BoardNoteLinks()
    var openSessionInFolder: @MainActor (SessionLaunch, String) -> Task<OpenSessionResult, Never>? = { _, _ in nil }
    var isStarting = false

    init(repos: @escaping @MainActor () -> [Repo], client: BkfClient = BkfClient()) {
        reposProvider = repos
        self.client = client
    }

    func beginQuickAdd(choice: AddTaskChoice, repoID: String? = nil) {
        presentAddForm(choice: choice, repoID: repoID)
    }

    func beginQuickAdd(_ draft: TaskDraft) {
        presentAddForm(draft: draft)
    }

    private func presentAddForm(draft: TaskDraft? = nil, choice: AddTaskChoice? = nil, repoID: String? = nil) {
        switch addPresentation.outcome(isStarting: isStarting) {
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
        }
    }

    private func rememberAdd(_ target: AddRepoTarget, shownRemoval: Bool?) {
        if let listed = target.listedRepoID { BoardStartMemory.rememberAddRepo(listed) }
        if let shownRemoval { BoardStartMemory.rememberRemoveSelection(shownRemoval) }
    }

    func dismissMessage() {
        message = nil
    }

    func report(_ text: String) {
        message = text
    }
}
