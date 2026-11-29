import AgenticCore
import Foundation
import Observation

/// Coordinates the usage panel: the last good snapshot, the last failure, the throttle, and the
/// refresh and timer tasks. The only process is the CodexBar command, run through `CodexBarUsage`
/// off the main actor. Views send intents here and render what this model publishes.
///
/// Refresh rules are `UsageThrottle`'s: every path (launch, timer, panel open, the button) asks it
/// first, and no two fetches overlap. Polling runs for as long as the app runs, active or not,
/// because the menu bar item is the app's main surface. The model is owned at app level, so it
/// exists with no window.
@MainActor
@Observable
final class UsageModel {
    static let siteURL = URL(string: "https://codexbar.app/")!
    /// A panel opened with data older than this asks for a fresh read.
    static let panelStaleInterval: TimeInterval = 60

    /// The last successful refresh. Kept when a later refresh fails.
    private(set) var snapshot: UsageSnapshot?
    /// The last refresh's failure, nil after a success.
    private(set) var error: CodexBarUsageError?
    private(set) var isRefreshing = false
    /// The providers the panel shows, saved in user defaults. The fetch reads both regardless.
    private(set) var visibility: UsageVisibility
    /// Why the last Codex sign-in could not start, nil when it started or none was tried.
    private(set) var codexSignInError: String?

    private let throttle: UsageThrottle
    private let defaults: UserDefaults
    private var lastStart: Date?
    private var refreshTask: Task<Void, Never>?
    private var timerTask: Task<Void, Never>?

    init(throttle: UsageThrottle = UsageThrottle(), defaults: UserDefaults = .standard) {
        self.throttle = throttle
        self.defaults = defaults
        visibility = UsageVisibility.stored(defaults)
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

    /// True when CodexBar reported `provider` as failed in the last snapshot.
    func failed(_ provider: UsageProvider) -> Bool {
        snapshot?.failedProviders.contains(provider) ?? false
    }

    // MARK: - Intents

    /// Shows or hides a provider in the panel and saves the choice. Hiding the last one is ignored.
    func setShown(_ provider: UsageProvider, _ shown: Bool) {
        visibility.set(provider, shown: shown)
        defaults.set(visibility.showsClaude, forKey: SettingsKeys.usageShowsClaude)
        defaults.set(visibility.showsCodex, forKey: SettingsKeys.usageShowsCodex)
    }

    /// Opens a new iTerm window that runs `codex login`. Agentic never touches the sign-in itself.
    func signInToCodex() {
        guard let codex = CodexLocator.find() else {
            codexSignInError = Strings.codexNotInstalled
            return
        }
        do {
            try AppleScriptRunner.run(CodexLogin.script(codex: codex))
            codexSignInError = nil
        } catch let failure as AppleScriptFailure {
            codexSignInError = Strings.codexSignInFailed(failure.message)
        } catch {
            codexSignInError = Strings.codexSignInFailed(error.localizedDescription)
        }
    }

    /// The app launched: refresh if due, then poll for as long as the model lives.
    func start() {
        refresh()
        scheduleTimer()
    }

    /// The panel opened: refreshes when there is no data or the data is older than
    /// `panelStaleInterval`. It is a manual request, so the 30-second rule still applies.
    func panelOpened(now: Date = Date()) {
        let isStale = snapshot.map { now.timeIntervalSince($0.fetchedAt) > Self.panelStaleInterval } ?? true
        guard isStale else { return }
        refresh(manual: true)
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
    /// one second, so the loop never spins. The task ends when the model is deallocated.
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

extension UsageVisibility {
    /// The agents the owner turned on, read from the saved keys. Both the usage panel and the start options read it.
    static func stored(_ defaults: UserDefaults = .standard) -> UsageVisibility {
        UsageVisibility(
            storedClaude: defaults.object(forKey: SettingsKeys.usageShowsClaude) as? Bool,
            storedCodex: defaults.object(forKey: SettingsKeys.usageShowsCodex) as? Bool
        )
    }
}
