import Foundation

public enum UsageRefreshTrigger: Sendable {
    case timer
    case panelOpened
    case button
}

public struct UsageReading: Equatable, Sendable {
    static let refreshInterval: TimeInterval = 300
    static let firstRetryInterval: TimeInterval = 60
    static let panelInterval: TimeInterval = 60
    static let buttonInterval: TimeInterval = 30
    static let longestUnmarkedAge: TimeInterval = 900

    public private(set) var usage: ProviderUsage?
    public private(set) var failure: CodexBarUsageError?
    public private(set) var isRunning = false
    private var readAt: Date?
    private var startedAt: Date?
    private var failureCount = 0

    public init() {}

    public func isDue(_ trigger: UsageRefreshTrigger, now: Date) -> Bool {
        guard !isRunning else { return false }
        guard let startedAt else { return true }
        return now.timeIntervalSince(startedAt) >= interval(for: trigger)
    }

    public func ageToShow(now: Date) -> TimeInterval? {
        guard let readAt else { return nil }
        let age = now.timeIntervalSince(readAt)
        return failure != nil || age > Self.longestUnmarkedAge ? age : nil
    }

    public static func rows(
        _ providers: [UsageProvider], reading: (UsageProvider) -> UsageReading
    ) -> [UsageProvider] {
        let worthShowing = providers.filter { reading($0).usage != nil || reading($0).failure == nil }
        return worthShowing.isEmpty ? providers : worthShowing
    }

    public mutating func start(now: Date) {
        isRunning = true
        startedAt = now
    }

    public mutating func finish(_ result: Result<ProviderUsage, CodexBarUsageError>, now: Date) {
        isRunning = false
        switch result {
        case .success(let fresh):
            usage = fresh
            readAt = now
            failure = nil
            failureCount = 0
        case .failure(let reason):
            failure = reason
            failureCount += 1
        }
    }

    private func interval(for trigger: UsageRefreshTrigger) -> TimeInterval {
        switch trigger {
        case .timer: automaticInterval
        case .panelOpened: Self.panelInterval
        case .button: Self.buttonInterval
        }
    }

    private var automaticInterval: TimeInterval {
        guard failureCount > 0 else { return Self.refreshInterval }
        return min(Self.refreshInterval, Self.firstRetryInterval * pow(2, Double(failureCount - 1)))
    }
}
