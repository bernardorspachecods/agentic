/// What the "New To-do" form does with its content: makes a note from the description, only adds the to-do, adds
/// it and starts it, or opens a session with no task. The raw values are what the owner's choice is stored as, so they
/// must not change.
public enum AddTaskChoice: String, CaseIterable, Sendable {
    case note
    case add
    case start
    case session

    /// Whether the choice is remembered as the one the form opens on next time. Note and Claude never are: creating a
    /// note or opening a session does not change the choice the board's "+" opens on.
    public var isRemembered: Bool {
        self != .note && self != .session
    }

    /// Whether the choice may use the folder picked through Other…, a folder outside the repository list. Task and
    /// Claude only; Note and To-do create in the listed repos.
    public var allowsFolderOutsideList: Bool {
        self == .start || self == .session
    }
}
