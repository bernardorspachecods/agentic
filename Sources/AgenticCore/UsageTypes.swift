import Foundation

/// The providers whose usage Agentic reads. `other` exists only so that a provider we do not show
/// is recognized while decoding; it never becomes a `ProviderUsage`.
public enum UsageProvider: Equatable, Sendable {
    case claude
    case codex
    case other(String)

    public init(name: String) {
        switch name {
        case "claude": self = .claude
        case "codex": self = .codex
        default: self = .other(name)
        }
    }
}

/// One rate window: how much of it is used, when it resets and how long it lasts.
public struct UsageWindow: Equatable, Sendable {
    /// As given by CodexBar. Values outside 0...100 are kept; clamping is the UI's decision.
    public let usedPercent: Double
    public let resetsAt: Date
    public let windowMinutes: Int

    public init(usedPercent: Double, resetsAt: Date, windowMinutes: Int) {
        self.usedPercent = usedPercent
        self.resetsAt = resetsAt
        self.windowMinutes = windowMinutes
    }
}

/// The rhythm of a window: whether usage is ahead of or behind the time elapsed.
public struct UsagePace: Equatable, Sendable {
    /// Positive means ahead of the expected pace (in deficit); negative means in reserve.
    public let deltaPercent: Double
    public let expectedUsedPercent: Double?
    public let willLastToReset: Bool
    /// Seconds until the quota runs out, present when it will not last to the reset.
    public let etaSeconds: Double?

    public init(deltaPercent: Double, expectedUsedPercent: Double?, willLastToReset: Bool, etaSeconds: Double?) {
        self.deltaPercent = deltaPercent
        self.expectedUsedPercent = expectedUsedPercent
        self.willLastToReset = willLastToReset
        self.etaSeconds = etaSeconds
    }
}

/// A window beyond session and weekly, such as a model-scoped weekly limit.
public struct ExtraUsageWindow: Equatable, Sendable {
    public let title: String
    public let window: UsageWindow
}

/// The usage of one provider. Every window is optional: a provider that reports only some of them
/// still yields a value.
public struct ProviderUsage: Equatable, Sendable {
    public let provider: UsageProvider
    /// CodexBar's `primary` window.
    public let session: UsageWindow?
    /// CodexBar's `secondary` window.
    public let weekly: UsageWindow?
    public let extraWindows: [ExtraUsageWindow]
    public let sessionPace: UsagePace?
    public let weeklyPace: UsagePace?
    /// True when CodexBar reports exact data (`dataConfidence == "exact"`).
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

    /// True when the session or the weekly window has a pace that will not last to its reset.
    /// A window without a pace (no judgment) is never counted.
    public var hasWindowThatWillNotLast: Bool {
        [sessionPace, weeklyPace].contains { $0?.willLastToReset == false }
    }
}

/// One refresh of usage: Claude then Codex, in that order, whatever order they arrived in.
public struct UsageSnapshot: Equatable, Sendable {
    public let providers: [ProviderUsage]
    public let fetchedAt: Date

    public init(providers: [ProviderUsage], fetchedAt: Date) {
        self.providers = [UsageProvider.claude, .codex].compactMap { wanted in
            providers.first { $0.provider == wanted }
        }
        self.fetchedAt = fetchedAt
    }

    /// True when any provider has a window that will not last to its reset. This is the menu bar's
    /// attention state; an empty snapshot needs no attention.
    public var needsAttention: Bool {
        providers.contains { $0.hasWindowThatWillNotLast }
    }
}
