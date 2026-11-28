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

    public func shows(_ provider: UsageProvider) -> Bool {
        switch provider {
        case .claude: showsClaude
        case .codex: showsCodex
        case .other: false
        }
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
