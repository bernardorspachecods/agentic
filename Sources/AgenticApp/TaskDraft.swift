import AgenticCore
import AgenticCore
import Foundation

struct TaskDraft: Equatable {
    static let manualSource = "manual"

    let repoID: String?
    let title: String
    let body: String
    let source: String
    var choice: AddTaskChoice? = nil
    var selection: TaskSelection? = nil
}

struct TaskSelection: Equatable {
    enum Place: Equatable {
        case note(NoteKey)
        case file(URL)
    }

    let place: Place
    let text: String
    let range: NSRange
}

extension TaskDraft {
    /// Nil when there is no text to make a task from.
    static func fromSelection(
        _ text: String, root: URL, repoID: String?, source: String, choice: AddTaskChoice?, removable: TaskSelection?
    ) -> TaskDraft? {
        guard let made = SelectionDraft.make(selection: text, root: root) else { return nil }
        return TaskDraft(
            repoID: repoID, title: made.title, body: made.body, source: source, choice: choice, selection: removable
        )
    }
}

extension TaskSelection {
    /// Nil unless the editor still holds the text where it was selected.
    init?(place: Place, text: String, range: NSRange, in editor: String) {
        guard SelectionRemoval.holds(text, at: range, in: editor) else { return nil }
        self.init(place: place, text: text, range: range)
    }
}
