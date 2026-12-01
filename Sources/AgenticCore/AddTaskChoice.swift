public enum AddTaskChoice: String, CaseIterable, Sendable {
    case note
    case add
    case start
    case session

    public var isRemembered: Bool {
        self != .note && self != .session
    }

    public var allowsFolderOutsideList: Bool {
        self == .start || self == .session
    }
}
