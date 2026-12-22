public enum ShortcutOverride: Equatable, Sendable {
    case binding(ShortcutBinding)
    case none
}

public enum ShortcutChange: Equatable, Sendable {
    case applied
    case refused(ShortcutRefusal)
    case conflict(ShortcutAction)
}

public struct ShortcutSettings: Equatable, Sendable {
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

    public func binding(for action: ShortcutAction) -> ShortcutBinding? {
        if let override = overrides[action] {
            if case .binding(let binding) = override {
                return binding
            }
            return nil
        }
        return action.defaultBinding
    }

    public func action(for binding: ShortcutBinding, among actions: [ShortcutAction]) -> ShortcutAction? {
        actions.first { self.binding(for: $0) == binding }
    }

    public func conflict(for action: ShortcutAction, binding: ShortcutBinding) -> ShortcutAction? {
        ShortcutAction.allCases.first { other in
            other != action && self.binding(for: other) == binding
        }
    }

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

    public mutating func restoreDefaults() {
        overrides = [:]
    }
}
