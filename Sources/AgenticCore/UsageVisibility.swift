import Foundation

public struct UsageVisibility: Equatable, Sendable {
    public private(set) var showsClaude: Bool
    public private(set) var showsCodex: Bool

    public static let standard = UsageVisibility(showsClaude: true, showsCodex: false)

    public init(storedClaude: Bool?, storedCodex: Bool?) {
        let claude = storedClaude ?? Self.standard.showsClaude
        let codex = storedCodex ?? Self.standard.showsCodex
        self = claude || codex ? UsageVisibility(showsClaude: claude, showsCodex: codex) : .standard
    }

    private init(showsClaude: Bool, showsCodex: Bool) {
        self.showsClaude = showsClaude
        self.showsCodex = showsCodex
    }

    public var providers: [UsageProvider] {
        (showsClaude ? [.claude] : []) + (showsCodex ? [.codex] : [])
    }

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
