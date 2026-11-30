/// Every shortcut the app has: one case per menu command that takes one. The raw value is the stable id
/// stored in the defaults, so it must not change.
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

    /// The heading levels 1 to 3, in order.
    public static let headings: [ShortcutAction] = [.heading1, .heading2, .heading3]

    /// The binding the action has until the owner changes it; nil when it has none by default. The headings,
    /// the Card actions and the sidebar actions have none.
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
