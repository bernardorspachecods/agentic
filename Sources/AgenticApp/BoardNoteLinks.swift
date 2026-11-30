import AgenticCore

/// What the board asks the notes side for. The board does not know notes: the app sets these (`AgenticMain`), and
/// nothing is asked until they are set.
@MainActor
struct BoardNoteLinks {
    /// Takes a started to-do's selected text out of its note, once the launch succeeded; returns whether it was removed.
    var removeSelectedText: @MainActor (TaskSelection) -> Bool = { _ in false }
    /// The sheet's Note: makes the note in `repoID`, holding `text` (blank makes an empty note), and selects it. Returns
    /// nil once the note exists; otherwise the message the form shows, with nothing left on disk.
    var createNote: @MainActor (_ repoID: String, _ text: String) -> String? = { _, _ in Strings.createFailed }
    /// The panel's Note: makes the note in `repoID`, holding `text`, without selecting it or showing the Notes section.
    /// Same return as `createNote`.
    var createNoteFromPanel: @MainActor (_ repoID: String, _ text: String) -> String? = { _, _ in Strings.createFailed }
}
