import Foundation

public struct UsageVisibility: Equatable, Sendable {
    public private(set) var showsClaude: Bool
    public private(set) var showsCodex: Bool
    public private(set) var showsAntigravity: Bool

    public static let standard = UsageVisibility(showsClaude: true, showsCodex: false, showsAntigravity: false)

    public init(storedClaude: Bool?, storedCodex: Bool?, storedAntigravity: Bool? = nil) {
        let claude = storedClaude ?? Self.standard.showsClaude
        let codex = storedCodex ?? Self.standard.showsCodex
        let antigravity = storedAntigravity ?? Self.standard.showsAntigravity
        self = claude || codex || antigravity
            ? UsageVisibility(showsClaude: claude, showsCodex: codex, showsAntigravity: antigravity)
            : .standard
    }

    private init(showsClaude: Bool, showsCodex: Bool, showsAntigravity: Bool) {
        self.showsClaude = showsClaude
        self.showsCodex = showsCodex
        self.showsAntigravity = showsAntigravity
    }

    public var providers: [UsageProvider] {
        UsageProvider.known.filter { shows($0) }
    }

    public var implementers: [TaskImplementer] {
        TaskImplementer.allCases.filter { shows($0) }
    }

    public func shows(_ provider: UsageProvider) -> Bool {
        switch provider {
        case .claude: showsClaude
        case .codex: showsCodex
        case .antigravity: showsAntigravity
        case .other: false
        }
    }

    public func shows(_ implementer: TaskImplementer) -> Bool {
        shows(implementer.usageProvider)
    }

    public func effective(_ implementer: TaskImplementer) -> TaskImplementer {
        shows(implementer) ? implementer : (implementers.first ?? .claude)
    }

    public func canChange(_ provider: UsageProvider) -> Bool {
        !shows(provider) || providers.count > 1
    }

    public mutating func set(_ provider: UsageProvider, shown: Bool) {
        guard shown || canChange(provider) else { return }
        switch provider {
        case .claude: showsClaude = shown
        case .codex: showsCodex = shown
        case .antigravity: showsAntigravity = shown
        case .other: break
        }
    }
}

extension TaskImplementer {
    public var usageProvider: UsageProvider {
        switch self {
        case .claude: .claude
        case .codex: .codex
        }
    }
}
