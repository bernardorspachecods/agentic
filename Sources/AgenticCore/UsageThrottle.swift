import Foundation

/// Decides whether a usage refresh may start now. Pure: the caller passes the clock's time, so the
/// rules are checked without waiting. Rules: never while a refresh is running; a refresh that is
/// not manual waits `minimumInterval` after the last start; a manual request is allowed once the
/// last start is more than `manualQuietInterval` ago.
public struct UsageThrottle: Equatable, Sendable {
    public let minimumInterval: TimeInterval
    public let manualQuietInterval: TimeInterval

    public init(minimumInterval: TimeInterval = 300, manualQuietInterval: TimeInterval = 30) {
        self.minimumInterval = minimumInterval
        self.manualQuietInterval = manualQuietInterval
    }

    /// `lastStart` is when the previous refresh started, or nil when none has.
    public func isDue(running: Bool, lastStart: Date?, now: Date, manual: Bool) -> Bool {
        guard !running else { return false }
        guard let lastStart else { return true }
        let elapsed = now.timeIntervalSince(lastStart)
        return manual ? elapsed > manualQuietInterval : elapsed >= minimumInterval
    }
}
