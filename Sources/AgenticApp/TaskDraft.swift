import AgenticCore
import Foundation

/// What the "New To-do" sheet starts with when it is opened from somewhere other than the board's "+",
/// such as the notes window's "New To-do from Selection" or a selection's context menu.
struct TaskDraft: Equatable {
    /// The source of a to-do the user adds by hand.
    static let manualSource = "manual"

    /// The repo the sheet opens on. Nil when the draft names none (a selection in Daily), so the sheet picks as
    /// `AddRepoChoice` does.
    let repoID: String?
    let title: String
    let body: String
    let source: String
    /// The choice the sheet opens on: Note (the "+" in Notes), To-do or Task. Nil keeps the one the owner used last.
    var choice: AddTaskChoice? = nil
    /// Where the selected text is, when a started to-do may take it out of its note. Nil when it cannot be removed.
    var selection: TaskSelection? = nil
}

/// The selected text a to-do was made from, with the place it is in and its range when the draft was made.
struct TaskSelection: Equatable {
    enum Place: Equatable {
        /// A note of the notes list.
        case note(NoteKey)
        /// The Daily file at this URL.
        case daily(URL)
    }

    let place: Place
    /// The selected text as the editor had it. The body's images are rewritten, so the body cannot find it.
    let text: String
    /// The selection's UTF-16 range in the editor's text when the draft was made.
    let range: NSRange
}
