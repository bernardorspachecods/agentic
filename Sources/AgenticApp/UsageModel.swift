import AgenticCore
import Foundation
import Observation

@MainActor
@Observable
final class UsageModel {
    static let siteURL = URL(string: "https://codexbar.app/")!
    static let panelStaleInterval: TimeInterval = 60

    private(set) var snapshot: UsageSnapshot?
    private(set) var error: CodexBarUsageError?
    private(set) var isRefreshing = false
    private(set) var visibility: UsageVisibility
    private(set) var codexSignInError: String?

    private let throttle: UsageThrottle
    private let defaults: UserDefaults
    private var lastStart: Date?
    private var refreshesAgain = false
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

    var failureReason: String? {
        error.map(UsageMessages.reason(for:))
    }

    func usage(for provider: UsageProvider) -> ProviderUsage? {
        snapshot?.providers.first { $0.provider == provider }
    }

    func failed(_ provider: UsageProvider) -> Bool {
        snapshot?.failedProviders.contains(provider) ?? false
    }

    func setShown(_ provider: UsageProvider, _ shown: Bool) {
        visibility.set(provider, shown: shown)
        defaults.set(visibility.showsClaude, forKey: SettingsKeys.usageShowsClaude)
        defaults.set(visibility.showsCodex, forKey: SettingsKeys.usageShowsCodex)
        defaults.set(visibility.showsAntigravity, forKey: SettingsKeys.usageShowsAntigravity)
        if shown { refreshNow() }
    }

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

    func start() {
        refresh()
        scheduleTimer()
    }

    func panelOpened(now: Date = Date()) {
        let isStale = snapshot.map { now.timeIntervalSince($0.fetchedAt) > Self.panelStaleInterval } ?? true
        guard isStale else { return }
        refresh(manual: true)
    }

    func refresh(manual: Bool = false) {
        guard throttle.isDue(running: isRefreshing, lastStart: lastStart, now: Date(), manual: manual) else {
            return
        }
        startFetch()
    }

    private func refreshNow() {
        guard !isRefreshing else {
            refreshesAgain = true
            return
        }
        startFetch()
    }

    private func startFetch() {
        lastStart = Date()
        isRefreshing = true
        refreshTask = Task {
            let outcome = await Self.fetchOutcome(includingAntigravity: visibility.showsAntigravity)
            guard !Task.isCancelled else { return }
            apply(outcome)
        }
    }

    fileprivate enum FetchOutcome: Sendable {
        case success(UsageSnapshot)
        case failure(CodexBarUsageError)
    }

    private nonisolated static func fetchOutcome(includingAntigravity: Bool) async -> FetchOutcome {
        await Task.detached(priority: .utility) { () -> FetchOutcome in
            guard let executable = CodexBarLocator.find() else { return .failure(.cliNotFound) }
            do {
                return .success(try CodexBarUsage(executable: executable).fetch(includingAntigravity: includingAntigravity))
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
        if refreshesAgain {
            refreshesAgain = false
            startFetch()
        }
    }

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
    static func stored(_ defaults: UserDefaults = .standard) -> UsageVisibility {
        UsageVisibility(
            storedClaude: defaults.object(forKey: SettingsKeys.usageShowsClaude) as? Bool,
            storedCodex: defaults.object(forKey: SettingsKeys.usageShowsCodex) as? Bool,
            storedAntigravity: defaults.object(forKey: SettingsKeys.usageShowsAntigravity) as? Bool
        )
    }
}
