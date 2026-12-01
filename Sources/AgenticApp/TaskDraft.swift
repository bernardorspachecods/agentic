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
        case daily(URL)
    }

    let place: Place
    let text: String
    let range: NSRange
}
