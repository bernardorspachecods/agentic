import AgenticCore
import Foundation
import Observation

/// Coordinates the usage footer: the last good snapshot, the last failure, the throttle, and the
/// refresh and timer tasks. The only process is the CodexBar command, run through `CodexBarUsage`
/// off the main actor. Views send intents here and render what this model publishes.
///
/// Refresh rules are `UsageThrottle`'s: every path (launch, timer, activation, the button) asks it
/// first, and no two fetches overlap. Polling runs only while the app is active.
@MainActor
@Observable
final class UsageModel {
    static let siteURL = URL(string: "https://codexbar.app/")!

    /// The last successful refresh. Kept when a later refresh fails.
    private(set) var snapshot: UsageSnapshot?
    /// The last refresh's failure, nil after a success.
    private(set) var error: CodexBarUsageError?
    private(set) var isRefreshing = false

    private let throttle: UsageThrottle
    private var lastStart: Date?
    private var refreshTask: Task<Void, Never>?
    private var timerTask: Task<Void, Never>?

    init(throttle: UsageThrottle = UsageThrottle()) {
        self.throttle = throttle
    }

    isolated deinit {
        refreshTask?.cancel()
        timerTask?.cancel()
    }

    /// The reason for the last failure in words, nil when the last refresh succeeded.
    var failureReason: String? {
        error.map(UsageMessages.reason(for:))
    }

    func usage(for provider: UsageProvider) -> ProviderUsage? {
        snapshot?.providers.first { $0.provider == provider }
    }

    // MARK: - Intents

    /// The window appeared or the app became active: refresh if due, then poll.
    func start() {
        refresh()
        scheduleTimer()
    }

    /// The app resigned active: polling stops. A fetch already running finishes on its own.
    func pause() {
        timerTask?.cancel()
        timerTask = nil
    }

    /// Refreshes when the throttle allows it. A manual request (the button) follows the 30-second rule.
    func refresh(manual: Bool = false) {
        let now = Date()
        guard throttle.isDue(running: isRefreshing, lastStart: lastStart, now: now, manual: manual) else {
            return
        }
        lastStart = now
        isRefreshing = true
        refreshTask = Task {
            let outcome = await Self.fetchOutcome()
            guard !Task.isCancelled else { return }
            apply(outcome)
        }
    }

    // MARK: - Private

    fileprivate enum FetchOutcome: Sendable {
        case success(UsageSnapshot)
        case failure(CodexBarUsageError)
    }

    /// Finds CodexBar and reads its usage. Not on the main actor.
    private nonisolated static func fetchOutcome() async -> FetchOutcome {
        await Task.detached(priority: .utility) { () -> FetchOutcome in
            guard let executable = CodexBarLocator.find() else { return .failure(.cliNotFound) }
            do {
                return .success(try CodexBarUsage(executable: executable).fetch())
            } catch let failure as CodexBarUsageError {
                return .failure(failure)
            } catch {
                return .failure(.unrecognizedFormat)
            }
        }.value
    }

    private func apply(_ outcome: FetchOutcome) {
        isRefreshing = false
        switch outcome {
        case .success(let fresh):
            snapshot = fresh
            error = nil
        case .failure(let failure):
            error = failure
        }
    }

    /// Polls: waits until an automatic refresh can be due, then asks the throttle. Waits at least
    /// one second, so the loop never spins.
    private func scheduleTimer() {
        timerTask?.cancel()
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let delay = self?.delayUntilNextRefresh() else { return }
                try? await Task.sleep(for: .seconds(delay))
                guard !Task.isCancelled, let self else { return }
                self.refresh()
            }
        }
    }

    private func delayUntilNextRefresh() -> Double {
        guard let lastStart else { return 1 }
        let due = lastStart.addingTimeInterval(throttle.minimumInterval)
        return max(1, due.timeIntervalSinceNow + 0.5)
    }
}
