import AgenticCore
import Foundation

/// The rules of the "Add To-do" form: the title a to-do is added with, and when Add is enabled. The form's
/// intents (open, close, add) stay in `BoardModel.swift`, where they own the presentation state.
extension BoardModel {
    /// The title of the to-do the sheet adds: the typed title for Add; for Start, the title the description
    /// gives (`TaskTitle.fromSelection`), since Start has no title field. Nil when there is no title.
    nonisolated static func addedTitle(typed: String, body: String, start: BoardStartValues?) -> String? {
        start == nil ? (try? TaskTitle.clean(typed)) : TaskTitle.fromSelection(body)
    }

    /// Add is enabled when a repo is chosen and the to-do has a title: the typed one for Add, the description's for
    /// Start. Start also needs values that can start (`startProblem`).
    func canAddTask(title: String, body: String, repoID: String?, start: BoardStartValues?) -> Bool {
        guard repoID != nil, Self.addedTitle(typed: title, body: body, start: start) != nil else { return false }
        guard let start else { return true }
        return startProblem(start) == nil
    }
}
