import Foundation

public struct UsageThrottle: Equatable, Sendable {
    public let minimumInterval: TimeInterval
    public let manualQuietInterval: TimeInterval

    public init(minimumInterval: TimeInterval = 300, manualQuietInterval: TimeInterval = 30) {
        self.minimumInterval = minimumInterval
        self.manualQuietInterval = manualQuietInterval
    }

    public func isDue(running: Bool, lastStart: Date?, now: Date, manual: Bool) -> Bool {
        guard !running else { return false }
        guard let lastStart else { return true }
        let elapsed = now.timeIntervalSince(lastStart)
        return manual ? elapsed > manualQuietInterval : elapsed >= minimumInterval
    }
}
