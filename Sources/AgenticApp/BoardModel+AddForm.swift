import AgenticCore
import Foundation

/// The rules of the "New To-do" form: the title a to-do is added with, and when Add is enabled. The form's
/// intents (open, close, add) stay in `BoardModel.swift`, where they own the presentation state.
extension BoardModel {
    /// The repo the form opens on, by `AddRepoChoice`: the draft's, the board's filter, the repo last used to add or
    /// start a to-do, else the first available one. Nil when no repo is available.
    func openingAddRepoID(for draft: TaskDraft?) -> String? {
        AddRepoChoice.defaultRepoID(
            draft: draft?.repoID, selected: selectedRepoID, remembered: BoardStartMemory.addRepoID(),
            available: availableRepos.map(\.id)
        )
    }

    /// The title of the to-do the sheet adds: the typed title for To-do; for Task, the title the description
    /// gives (`TaskTitle.fromSelection`), since Start has no title field. Nil when there is no title.
    nonisolated static func addedTitle(typed: String, body: String, start: BoardStartValues?) -> String? {
        start == nil ? (try? TaskTitle.clean(typed)) : TaskTitle.fromSelection(body)
    }

    /// True when the draft has a selection, so the New To-do sheet shows the "Remove selected text from note" toggle
    /// under its Task choice.
    var offersSelectionToggle: Bool {
        addDraft?.selection != nil
    }

    /// The selection a started to-do takes out of its note: only when the outcome is `remove`, that is the toggle is on
    /// and the description still holds the draft's text. Nil for a draft with no selection, and when the toggle is off.
    func selectionToRemove(description: String, removes: Bool) -> TaskSelection? {
        guard let draft = addDraft, let selection = draft.selection,
              SelectionRemoval.outcome(removes: removes, description: description, draftBody: draft.body) == .remove
        else { return nil }
        return selection
    }

    /// True while the draft's selection stays in its note because the description no longer holds all of it, with the
    /// toggle on. The form says so before the start; with the toggle off it says nothing.
    func keepsSelectionText(description: String, removes: Bool) -> Bool {
        guard let draft = addDraft, draft.selection != nil else { return false }
        return SelectionRemoval.outcome(removes: removes, description: description, draftBody: draft.body)
            == .keptDescriptionChanged
    }

    /// Takes the selection out of its note once its task started. A refusal is added to the board's message, with
    /// no other change: the task started and the text stays.
    func removeStartedSelection(_ selection: TaskSelection) {
        if !noteLinks.removeSelectedText(selection) { reportBelow(Strings.selectionNotRemoved) }
    }

    /// The Note choice's Create: makes the note in `repoID` with the description's text, then closes the form. The
    /// place picks the link: the sheet's also shows the Notes section, the panel's does not. A failure stays on the form
    /// as the board's message, with everything typed kept.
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

    /// Add is enabled when a repo or folder is chosen and the to-do has a title: the typed one for To-do, the description's
    /// for Task. Task also needs values that can start (`startProblem`).
    func canAddTask(title: String, body: String, target: AddRepoTarget?, start: BoardStartValues?) -> Bool {
        guard target != nil, Self.addedTitle(typed: title, body: body, start: start) != nil else { return false }
        guard let start else { return true }
        return startProblem(start) == nil
    }

    /// The folder picker of the form failed. A cancel changes nothing; any other failure is the form's message.
    func folderPickFailed(_ error: Error) {
        guard !FolderPicker.isCancel(error) else { return }
        report(Strings.importFailed)
    }
}
