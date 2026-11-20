/// The modifier keys of a shortcut. `symbolOrder` is the display order: Control, Option, Shift, Command.
public struct ShortcutModifiers: OptionSet, Equatable, Hashable, Sendable {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static let control = ShortcutModifiers(rawValue: 1 << 0)
    public static let option = ShortcutModifiers(rawValue: 1 << 1)
    public static let shift = ShortcutModifiers(rawValue: 1 << 2)
    public static let command = ShortcutModifiers(rawValue: 1 << 3)

    /// Each modifier with its symbol, in display order.
    static let symbolOrder: [(modifier: ShortcutModifiers, symbol: Character)] = [
        (.control, "⌃"), (.option, "⌥"), (.shift, "⇧"), (.command, "⌘"),
    ]
}

/// Why a binding cannot be assigned to an action.
public enum ShortcutRefusal: Equatable, Sendable {
    /// The key is not a letter, digit, punctuation or symbol that can be typed as a shortcut.
    case unsupportedKey
    /// Neither Command nor Control is held, so a plain key would be taken from the editor's typing.
    case needsCommandOrControl
    /// macOS or the text editing commands keep this shortcut for themselves.
    case reserved
}

/// One key with its modifiers, such as Shift+Command+T. The key is stored lowercased, so the same key
/// typed with or without Shift is the same binding.
public struct ShortcutBinding: Equatable, Hashable, Sendable {
    public let key: Character
    public let modifiers: ShortcutModifiers

    public init(key: Character, modifiers: ShortcutModifiers) {
        self.key = String(key).lowercased().first ?? key
        self.modifiers = modifiers
    }

    /// The shortcuts that macOS and the text editing commands keep, which an owner cannot assign.
    public static let reserved: Set<ShortcutBinding> = [
        ShortcutBinding(key: "q", modifiers: .command),
        ShortcutBinding(key: "w", modifiers: .command),
        ShortcutBinding(key: "h", modifiers: .command),
        ShortcutBinding(key: "m", modifiers: .command),
        ShortcutBinding(key: ",", modifiers: .command),
        ShortcutBinding(key: "c", modifiers: .command),
        ShortcutBinding(key: "v", modifiers: .command),
        ShortcutBinding(key: "x", modifiers: .command),
        ShortcutBinding(key: "a", modifiers: .command),
        ShortcutBinding(key: "z", modifiers: .command),
        ShortcutBinding(key: "z", modifiers: [.command, .shift]),
    ]

    /// Why this binding cannot be assigned, or nil when it can.
    public var refusal: ShortcutRefusal? {
        if !Self.isSupportedKey(key) {
            return .unsupportedKey
        }
        if modifiers.isDisjoint(with: [.command, .control]) {
            return .needsCommandOrControl
        }
        if Self.reserved.contains(self) {
            return .reserved
        }
        return nil
    }

    /// The canonical text, such as "⇧⌘T": the modifier symbols in display order, then the key in capitals.
    public var display: String {
        let symbols = ShortcutModifiers.symbolOrder
            .filter { modifiers.contains($0.modifier) }
            .map(\.symbol)
        return String(symbols) + String(key).uppercased()
    }

    /// Reads the text that `display` produces (any order of the symbols, and a lowercase key, are accepted).
    /// Nil for any other text, and for a binding that `refusal` refuses.
    public init?(parsing text: String) {
        var modifiers: ShortcutModifiers = []
        var key: Character?
        for character in text {
            if let modifier = ShortcutModifiers.symbolOrder.first(where: { $0.symbol == character })?.modifier {
                guard !modifiers.contains(modifier) else { return nil }
                modifiers.insert(modifier)
            } else if key == nil {
                key = character
            } else {
                return nil
            }
        }
        guard let key else { return nil }
        let binding = ShortcutBinding(key: key, modifiers: modifiers)
        guard binding.refusal == nil else { return nil }
        self = binding
    }

    /// Letters, digits, punctuation and symbols, but never a space or a modifier symbol.
    private static func isSupportedKey(_ key: Character) -> Bool {
        if ShortcutModifiers.symbolOrder.contains(where: { $0.symbol == key }) || key.isWhitespace {
            return false
        }
        return key.isLetter || key.isNumber || key.isPunctuation || key.isSymbol
    }
}
