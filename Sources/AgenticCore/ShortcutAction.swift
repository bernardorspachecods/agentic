public enum ShortcutAction: String, CaseIterable, Sendable {
    case newNote
    case addSelectionToBoard
    case bold
    case showNotes
    case showBoard
    case heading1
    case heading2
    case heading3
    case cardOpenDetails
    case cardStart
    case cardShowWindow
    case cardEnterMerge
    case cardLeaveMerge
    case cardDelete
    case expandAllRepositories
    case collapseAllRepositories

    public static let headings: [ShortcutAction] = [.heading1, .heading2, .heading3]

    public var defaultBinding: ShortcutBinding? {
        switch self {
        case .newNote: ShortcutBinding(key: "n", modifiers: .command)
        case .addSelectionToBoard: ShortcutBinding(key: "t", modifiers: [.command, .shift])
        case .bold: ShortcutBinding(key: "b", modifiers: .command)
        case .showNotes: ShortcutBinding(key: "1", modifiers: .command)
        case .showBoard: ShortcutBinding(key: "2", modifiers: .command)
        case .heading1, .heading2, .heading3: nil
        case .cardOpenDetails, .cardStart, .cardShowWindow, .cardEnterMerge, .cardLeaveMerge, .cardDelete: nil
        case .expandAllRepositories, .collapseAllRepositories: nil
        }
    }
}
