public enum AddTaskChoice: String, CaseIterable, Sendable {
    case note
    case start

    public var allowsFolderOutsideList: Bool {
        self == .start
    }
}
