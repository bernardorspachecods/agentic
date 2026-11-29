import Foundation

/// Which providers the menu bar panel shows. At least one is always shown: hiding the last one is
/// refused, so the panel never loses its usage rows by accident. The fetch reads both either way, so a
/// provider that is shown again has its numbers at once.
public struct UsageVisibility: Equatable, Sendable {
    public private(set) var showsClaude: Bool
    public private(set) var showsCodex: Bool

    /// Claude shown, Codex hidden: what the panel showed before the choice existed.
    public static let standard = UsageVisibility(showsClaude: true, showsCodex: false)

    /// A stored pair; one with both hidden falls back to `standard`. A missing value is nil.
    public init(storedClaude: Bool?, storedCodex: Bool?) {
        let claude = storedClaude ?? Self.standard.showsClaude
        let codex = storedCodex ?? Self.standard.showsCodex
        self = claude || codex ? UsageVisibility(showsClaude: claude, showsCodex: codex) : .standard
    }

    private init(showsClaude: Bool, showsCodex: Bool) {
        self.showsClaude = showsClaude
        self.showsCodex = showsCodex
    }

    /// The shown providers, Claude then Codex.
    public var providers: [UsageProvider] {
        (showsClaude ? [.claude] : []) + (showsCodex ? [.codex] : [])
    }

    /// The agents that are on, Claude then Codex. The same choice governs the usage panel and the start options.
    public var implementers: [TaskImplementer] {
        TaskImplementer.allCases.filter { shows($0) }
    }

    public func shows(_ provider: UsageProvider) -> Bool {
        switch provider {
        case .claude: showsClaude
        case .codex: showsCodex
        case .other: false
        }
    }

    public func shows(_ implementer: TaskImplementer) -> Bool {
        shows(implementer.usageProvider)
    }

    /// The agent a start slot uses: `implementer` when it is on, else the first agent that is on.
    public func effective(_ implementer: TaskImplementer) -> TaskImplementer {
        shows(implementer) ? implementer : (implementers.first ?? .claude)
    }

    /// False only for the one provider still shown, which cannot be hidden.
    public func canChange(_ provider: UsageProvider) -> Bool {
        !shows(provider) || providers.count > 1
    }

    /// Shows or hides `provider`. Hiding the last shown provider is ignored.
    public mutating func set(_ provider: UsageProvider, shown: Bool) {
        guard shown || canChange(provider) else { return }
        switch provider {
        case .claude: showsClaude = shown
        case .codex: showsCodex = shown
        case .other: break
        }
    }
}

extension TaskImplementer {
    /// The usage provider of the same agent, so one toggle per agent drives both the panel and the start options.
    public var usageProvider: UsageProvider {
        switch self {
        case .claude: .claude
        case .codex: .codex
        }
    }
}
