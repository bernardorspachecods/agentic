import Foundation

public enum UsageProvider: String, CaseIterable, Sendable {
    case claude
    case codex
    case antigravity
}

public struct UsageWindow: Equatable, Sendable {
    public static let sessionMinutes = 300
    public static let weeklyMinutes = 10_080
    static let smallestSpentForPace: Double = 5

    public let usedPercent: Double
    public let resetsAt: Date?
    public let windowMinutes: Int

    public init(usedPercent: Double, resetsAt: Date?, windowMinutes: Int) {
        self.usedPercent = usedPercent
        self.resetsAt = resetsAt
        self.windowMinutes = windowMinutes
    }

    public func runsOutBeforeReset(now: Date) -> Bool {
        guard let resetsAt, usedPercent >= Self.smallestSpentForPace else { return false }
        let remaining = resetsAt.timeIntervalSince(now)
        guard remaining > 0 else { return false }
        if usedPercent >= 100 { return true }
        let elapsed = Double(windowMinutes) * 60 - remaining
        guard elapsed > 0 else { return false }
        return (100 - usedPercent) * elapsed / usedPercent < remaining
    }
}

public struct ExtraUsageWindow: Equatable, Sendable {
    public let title: String
    public let window: UsageWindow
}

public struct ProviderUsage: Equatable, Sendable {
    public let session: UsageWindow?
    public let weekly: UsageWindow?
    public let extraWindows: [ExtraUsageWindow]
    public let isExact: Bool

    public init(session: UsageWindow?, weekly: UsageWindow?, extraWindows: [ExtraUsageWindow], isExact: Bool) {
        self.session = session
        self.weekly = weekly
        self.extraWindows = extraWindows
        self.isExact = isExact
    }
}
