import AgenticCore
import Foundation

extension NewTaskModel {
    func openingAddRepoID(for draft: TaskDraft?) -> String? {
        AddRepoChoice.defaultRepoID(
            draft: draft?.repoID, remembered: NewTaskMemory.addRepoID(), available: availableRepos.map(\.id)
        )
    }

    nonisolated static func writtenDescription(_ body: String) -> String? {
        TaskPrefill.written(body, prefill: TaskSettings.prefill())
    }

    nonisolated static func sessionTitle(body: String) -> String? {
        TaskTitle.fromSelection(TaskPrefill.nameSource(body: body, prefill: TaskSettings.prefill()))
    }

    var offersSelectionToggle: Bool {
        addDraft?.selection != nil
    }

    func selectionToRemove(removes: Bool) -> TaskSelection? {
        removes ? addDraft?.selection : nil
    }

    func removeStartedSelection(_ selection: TaskSelection) {
        if noteLinks.removeSelectedText(selection) { return }
        PanelLaunchAlert.present(Strings.selectionNotRemoved)
    }

    func createNote(repoID: String, text: String) {
        guard !isStarting else { return }
        if let failure = noteLinks.createNoteFromPanel(repoID, text) {
            report(failure)
            return
        }
        closeAddForm()
    }

    func canStartSession(target: AddRepoTarget?, start: NewTaskStartValues) -> Bool {
        target != nil && startProblem(start) == nil
    }

    func folderPickFailed(_ error: Error) {
        guard !FolderPicker.isCancel(error) else { return }
        report(Strings.importFailed)
    }
}
