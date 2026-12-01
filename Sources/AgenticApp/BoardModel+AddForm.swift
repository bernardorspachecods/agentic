import AgenticCore
import Foundation

extension BoardModel {
    func openingAddRepoID(for draft: TaskDraft?) -> String? {
        AddRepoChoice.defaultRepoID(
            draft: draft?.repoID, selected: selectedRepoID, remembered: BoardStartMemory.addRepoID(),
            available: availableRepos.map(\.id)
        )
    }

    nonisolated static func addedTitle(typed: String, body: String, start: BoardStartValues?) -> String? {
        start == nil ? (try? TaskTitle.clean(typed)) : TaskTitle.fromSelection(body)
    }

    var offersSelectionToggle: Bool {
        addDraft?.selection != nil
    }

    func selectionToRemove(description: String, removes: Bool) -> TaskSelection? {
        guard let draft = addDraft, let selection = draft.selection,
              SelectionRemoval.outcome(removes: removes, description: description, draftBody: draft.body) == .remove
        else { return nil }
        return selection
    }

    func keepsSelectionText(description: String, removes: Bool) -> Bool {
        guard let draft = addDraft, draft.selection != nil else { return false }
        return SelectionRemoval.outcome(removes: removes, description: description, draftBody: draft.body)
            == .keptDescriptionChanged
    }

    func removeStartedSelection(_ selection: TaskSelection) {
        if !noteLinks.removeSelectedText(selection) { reportBelow(Strings.selectionNotRemoved) }
    }

    func createNote(repoID: String, text: String) {
        guard !isStarting else { return }
        let failure = addPresentation == .panel
            ? noteLinks.createNoteFromPanel(repoID, text)
            : noteLinks.createNote(repoID, text)
        if let failure {
            report(failure)
            return
        }
        closeAddForm()
    }

    func canAddTask(title: String, body: String, target: AddRepoTarget?, start: BoardStartValues?) -> Bool {
        guard target != nil, Self.addedTitle(typed: title, body: body, start: start) != nil else { return false }
        guard let start else { return true }
        return startProblem(start) == nil
    }

    func folderPickFailed(_ error: Error) {
        guard !FolderPicker.isCancel(error) else { return }
        report(Strings.importFailed)
    }
}
