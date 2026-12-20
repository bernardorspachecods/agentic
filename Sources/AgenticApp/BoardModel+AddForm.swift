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
        if start == nil { return try? TaskTitle.clean(typed) }
        return TaskTitle.fromSelection(TaskPrefill.nameSource(body: body, prefill: TaskSettings.prefill()))
    }

    var offersSelectionToggle: Bool {
        addDraft?.selection != nil
    }

    func selectionToRemove(removes: Bool) -> TaskSelection? {
        removes ? addDraft?.selection : nil
    }

    func removeStartedSelection(_ selection: TaskSelection) {
        if noteLinks.removeSelectedText(selection) { return }
        // A quick form drops its message when it closes, so it needs an alert of its own.
        if addPresentation == .quick {
            PanelLaunchAlert.present(Strings.selectionNotRemoved)
        } else {
            reportBelow(Strings.selectionNotRemoved)
        }
    }

    func createNote(repoID: String, text: String) {
        guard !isStarting else { return }
        let failure = addPresentation == .quick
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
