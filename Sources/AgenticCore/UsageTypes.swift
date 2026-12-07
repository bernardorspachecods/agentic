import Foundation

public enum UsageProvider: Hashable, Sendable {
    case claude
    case codex
    case antigravity
    case other(String)

    public static let known: [UsageProvider] = [.claude, .codex, .antigravity]

    public init(name: String) {
        switch name {
        case "claude": self = .claude
        case "codex": self = .codex
        case "antigravity": self = .antigravity
        default: self = .other(name)
        }
    }
}

public struct UsageWindow: Equatable, Sendable {
    public let usedPercent: Double
    public let resetsAt: Date
    public let windowMinutes: Int

    public init(usedPercent: Double, resetsAt: Date, windowMinutes: Int) {
        self.usedPercent = usedPercent
        self.resetsAt = resetsAt
        self.windowMinutes = windowMinutes
    }
}

public struct UsagePace: Equatable, Sendable {
    public let deltaPercent: Double
    public let expectedUsedPercent: Double?
    public let willLastToReset: Bool
    public let etaSeconds: Double?

    public init(deltaPercent: Double, expectedUsedPercent: Double?, willLastToReset: Bool, etaSeconds: Double?) {
        self.deltaPercent = deltaPercent
        self.expectedUsedPercent = expectedUsedPercent
        self.willLastToReset = willLastToReset
        self.etaSeconds = etaSeconds
    }
}

public struct ExtraUsageWindow: Equatable, Sendable {
    public let title: String
    public let window: UsageWindow
}

public struct ProviderUsage: Equatable, Sendable {
    public let provider: UsageProvider
    public let session: UsageWindow?
    public let weekly: UsageWindow?
    public let extraWindows: [ExtraUsageWindow]
    public let sessionPace: UsagePace?
    public let weeklyPace: UsagePace?
    public let isExact: Bool
    public let updatedAt: Date?

    public init(
        provider: UsageProvider,
        session: UsageWindow?,
        weekly: UsageWindow?,
        extraWindows: [ExtraUsageWindow],
        sessionPace: UsagePace?,
        weeklyPace: UsagePace?,
        isExact: Bool,
        updatedAt: Date?
    ) {
        self.provider = provider
        self.session = session
        self.weekly = weekly
        self.extraWindows = extraWindows
        self.sessionPace = sessionPace
        self.weeklyPace = weeklyPace
        self.isExact = isExact
        self.updatedAt = updatedAt
    }
}

public struct UsageSnapshot: Equatable, Sendable {
    public let providers: [ProviderUsage]
    public let failedProviders: [UsageProvider]
    public let fetchedAt: Date

    public init(providers: [ProviderUsage], failedProviders: [UsageProvider] = [], fetchedAt: Date) {
        let known = UsageProvider.known
        let ordered = known.compactMap { wanted in
            providers.first { $0.provider == wanted }
        }
        let read = ordered.map(\.provider)
        self.providers = ordered
        self.failedProviders = known.filter { failedProviders.contains($0) && !read.contains($0) }
        self.fetchedAt = fetchedAt
    }
}
