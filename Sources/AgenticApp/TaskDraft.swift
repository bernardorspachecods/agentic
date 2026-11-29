/// What the "Add To-do" sheet starts with when it is opened from somewhere other than the board's "+",
/// such as the notes window's "Add Selection to Board" or a selection's context menu.
struct TaskDraft: Equatable {
    /// The source of a to-do the user adds by hand.
    static let manualSource = "manual"

    let repoID: String
    let title: String
    let body: String
    let source: String
    /// The choice the sheet opens on: Add or Start. Nil keeps the one the owner used last.
    var choice: AddTaskChoice? = nil
}
