import Foundation

extension UsagePace {
    public static func estimate(_ window: UsageWindow, now: Date) -> UsagePace? {
        let total = Double(window.windowMinutes) * 60
        let remaining = window.resetsAt.timeIntervalSince(now)
        let elapsed = total - remaining
        guard total > 0, remaining > 0, elapsed > 0, window.usedPercent > 0 else { return nil }
        let expected = elapsed / total * 100
        let eta = max(0, 100 - window.usedPercent) / (window.usedPercent / elapsed)
        return UsagePace(
            deltaPercent: window.usedPercent - expected,
            expectedUsedPercent: expected,
            willLastToReset: eta >= remaining,
            etaSeconds: eta
        )
    }
}

extension ProviderUsage {
    public func withEstimatedPace(now: Date) -> ProviderUsage {
        ProviderUsage(
            provider: provider, session: session, weekly: weekly, extraWindows: extraWindows,
            sessionPace: sessionPace ?? session.flatMap { UsagePace.estimate($0, now: now) },
            weeklyPace: weeklyPace ?? weekly.flatMap { UsagePace.estimate($0, now: now) },
            isExact: isExact, updatedAt: updatedAt
        )
    }
}
