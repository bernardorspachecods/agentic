/// What the owner set for one action: a binding, or none (the shortcut removed).
public enum ShortcutOverride: Equatable, Sendable {
    case binding(ShortcutBinding)
    case none
}

/// The outcome of assigning a binding to an action.
public enum ShortcutChange: Equatable, Sendable {
    case applied
    case refused(ShortcutRefusal)
    /// This other action already has the binding as its effective binding.
    case conflict(ShortcutAction)
}

/// The shortcuts the owner changed, over the defaults. An action's effective binding is its override when
/// it has one, otherwise its default. Stored as a dictionary of action id to binding text, with "none" for
/// a removed shortcut. The parser ignores unknown ids and invalid text, so a bad entry falls back to the default.
public struct ShortcutSettings: Equatable, Sendable {
    /// The stored text of a removed shortcut.
    public static let noneText = "none"

    public private(set) var overrides: [ShortcutAction: ShortcutOverride]

    public init(overrides: [ShortcutAction: ShortcutOverride] = [:]) {
        self.overrides = overrides
    }

    public init(stored: [String: String]) {
        var overrides: [ShortcutAction: ShortcutOverride] = [:]
        for (id, text) in stored {
            guard let action = ShortcutAction(rawValue: id) else { continue }
            if text == Self.noneText {
                overrides[action] = ShortcutOverride.none
            } else if let binding = ShortcutBinding(parsing: text) {
                overrides[action] = .binding(binding)
            }
        }
        self.overrides = overrides
    }

    /// The overrides as stored text: only what the owner changed, so an untouched action has no entry.
    public var stored: [String: String] {
        var result: [String: String] = [:]
        for (action, override) in overrides {
            switch override {
            case .none: result[action.rawValue] = Self.noneText
            case .binding(let binding): result[action.rawValue] = binding.display
            }
        }
        return result
    }

    /// The binding an action responds to now: its override, else its default.
    public func binding(for action: ShortcutAction) -> ShortcutBinding? {
        if let override = overrides[action] {
            if case .binding(let binding) = override {
                return binding
            }
            return nil
        }
        return action.defaultBinding
    }

    /// The other action that already responds to `binding`, or nil when none does.
    public func conflict(for action: ShortcutAction, binding: ShortcutBinding) -> ShortcutAction? {
        ShortcutAction.allCases.first { other in
            other != action && self.binding(for: other) == binding
        }
    }

    /// Assigns a binding, or removes the shortcut when `binding` is nil. A refused or conflicting binding
    /// changes nothing.
    public mutating func assign(_ binding: ShortcutBinding?, to action: ShortcutAction) -> ShortcutChange {
        guard let binding else {
            overrides[action] = ShortcutOverride.none
            return .applied
        }
        if let refusal = binding.refusal {
            return .refused(refusal)
        }
        if let other = conflict(for: action, binding: binding) {
            return .conflict(other)
        }
        overrides[action] = .binding(binding)
        return .applied
    }

    /// Drops every override, so each action responds to its default again.
    public mutating func restoreDefaults() {
        overrides = [:]
    }
}
