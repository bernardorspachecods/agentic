import AgenticCore
import Foundation

/// The rules of the "Add To-do" form: the title a to-do is added with, and when Add is enabled. The form's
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

    /// The title of the to-do the sheet adds: the typed title for Add; for Start, the title the description
    /// gives (`TaskTitle.fromSelection`), since Start has no title field. Nil when there is no title.
    nonisolated static func addedTitle(typed: String, body: String, start: BoardStartValues?) -> String? {
        start == nil ? (try? TaskTitle.clean(typed)) : TaskTitle.fromSelection(body)
    }

    /// The selection a started to-do takes out of its note, when the description still holds the draft's text. Nil for
    /// Add, for a draft with no removable selection, and when the description no longer holds the draft's text.
    func selectionToRemove(description: String) -> TaskSelection? {
        guard let draft = addDraft, let selection = draft.selection,
              SelectionRemoval.description(description, contains: draft.body) else { return nil }
        return selection
    }

    /// True while the draft's selection stays in its note whatever Start does, because the description no longer holds
    /// all of it. The form says so before the start.
    func keepsSelectionText(description: String) -> Bool {
        addDraft?.selection != nil && selectionToRemove(description: description) == nil
    }

    /// Takes the selection out of its note once its task started. A refusal is added to the board's message, with
    /// no other change: the task started and the text stays.
    func removeStartedSelection(_ selection: TaskSelection) {
        if !noteLinks.removeSelectedText(selection) { reportBelow(Strings.selectionNotRemoved) }
    }

    /// The Note choice's Create: makes the note in `repoID` with the description's text, then closes the form. A failure
    /// stays on the form as the board's message, with everything typed kept.
    func createNote(repoID: String, text: String) {
        guard !isStarting else { return }
        if let failure = noteLinks.createNote(repoID, text) {
            report(failure)
            return
        }
        closeAddForm()
    }

    /// Add is enabled when a repo or folder is chosen and the to-do has a title: the typed one for Add, the description's
    /// for Start. Start also needs values that can start (`startProblem`).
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
