/// What the "Add To-do" form does with its content: makes a note from the description, only adds the to-do, or adds
/// it and starts it. The raw values are what the owner's choice is stored as, so they must not change.
public enum AddTaskChoice: String, CaseIterable, Sendable {
    case note
    case add
    case start

    /// Whether the choice is remembered as the one the form opens on next time. Note never is: creating a note does not
    /// change the choice the board's "+" opens on.
    public var isRemembered: Bool {
        self != .note
    }
}
