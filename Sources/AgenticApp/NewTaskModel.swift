import AgenticCore
import Foundation
import Observation

@MainActor
struct NewTaskNoteLinks {
    var removeSelectedText: @MainActor (TaskSelection) -> Bool = { _ in false }
    var createNoteFromPanel: @MainActor (_ repoID: String, _ text: String) -> String? = { _, _ in Strings.createFailed }
}

@MainActor
@Observable
final class NewTaskModel {
    let reposProvider: @MainActor () -> [Repo]
    let client: BkfClient
    private(set) var availableRepos: [Repo] = []
    private(set) var message: String?
    private(set) var addPresentation: AddPresentation = .none
    var showNewTaskPanel: @MainActor () -> Void = {}
    private(set) var addDraft: TaskDraft?
    private(set) var addFormRequest: AddFormRequest?
    private var addFormRequestCount = 0
    var noteLinks = NewTaskNoteLinks()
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
                    choice: draft.choice, repoID: draft.repoID, body: draft.body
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
        choice: AddTaskChoice?, repoID: String?, body: String = ""
    ) -> AddFormRequest {
        addFormRequestCount += 1
        return AddFormRequest(choice: choice, repoID: repoID, serial: addFormRequestCount, body: body)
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

    func addTask(target: AddRepoTarget, body: String, start: NewTaskStartValues) {
        guard !isStarting, target.isAllowed(for: .start) else { return }
        guard let title = Self.addedTitle(body: body) else {
            message = Strings.blankTaskTitle
            return
        }
        guard let folder = folderPath(for: target) else {
            message = Strings.unknownRepo
            return
        }
        do {
            try Self.requireFolder(folder)
        } catch {
            message = NewTaskMessages.message(for: error)
            return
        }
        guard let options = try? start.launchOptions() else { return }
        let removal = selectionToRemove(removes: start.removesSelection)
        let shownRemoval: Bool? = offersSelectionToggle ? start.removesSelection : nil
        isStarting = true
        Task {
            rememberAdd(target, shownRemoval: shownRemoval)
            let launch = StartTarget(name: title, heading: nil, body: body, folder: folder)
            if await runStart(launch, options: options) {
                if let removal { removeStartedSelection(removal) }
                closeAddForm()
            }
            isStarting = false
        }
    }

    private func rememberAdd(_ target: AddRepoTarget, shownRemoval: Bool?) {
        if let listed = target.listedRepoID { NewTaskMemory.rememberAddRepo(listed) }
        if let shownRemoval { NewTaskMemory.rememberRemoveSelection(shownRemoval) }
    }

    func dismissMessage() {
        message = nil
    }

    func report(_ text: String) {
        message = text
    }
}
