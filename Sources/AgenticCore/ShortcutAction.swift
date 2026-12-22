public enum ShortcutAction: String, CaseIterable, Sendable {
    case newNote
    case bold
    case heading1
    case heading2
    case heading3
    case toggleSidePanel

    public static let headings: [ShortcutAction] = [.heading1, .heading2, .heading3]

    public var defaultBinding: ShortcutBinding? {
        switch self {
        case .newNote: ShortcutBinding(key: "n", modifiers: .command)
        case .bold: ShortcutBinding(key: "b", modifiers: .command)
        case .heading1, .heading2, .heading3: nil
        case .toggleSidePanel: ShortcutBinding(key: "n", modifiers: [.control, .option])
        }
    }
}
