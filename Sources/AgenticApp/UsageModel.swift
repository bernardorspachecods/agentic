import AgenticCore
import Foundation
import Observation

@MainActor
@Observable
final class UsageModel {
    static let siteURL = URL(string: "https://codexbar.app/")!
    static let timerInterval: Duration = .seconds(30)

    private(set) var visibility: UsageVisibility
    private(set) var codexSignInError: String?
    private var readings: [UsageProvider: UsageReading] = [:]

    private let defaults: UserDefaults
    private var timerTask: Task<Void, Never>?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        visibility = UsageVisibility.stored(defaults)
    }

    isolated deinit {
        timerTask?.cancel()
    }

    var isCodexBarMissing: Bool {
        visibility.providers.contains {
            let reading = reading(for: $0)
            return reading.usage == nil && reading.failure == .cliNotFound
        }
    }

    func reading(for provider: UsageProvider) -> UsageReading {
        readings[provider] ?? UsageReading()
    }

    func setShown(_ provider: UsageProvider, _ shown: Bool) {
        visibility.set(provider, shown: shown)
        defaults.set(visibility.showsClaude, forKey: SettingsKeys.usageShowsClaude)
        defaults.set(visibility.showsCodex, forKey: SettingsKeys.usageShowsCodex)
        defaults.set(visibility.showsAntigravity, forKey: SettingsKeys.usageShowsAntigravity)
        refresh(.button)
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
        timerTask?.cancel()
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                self?.refresh(.timer)
                try? await Task.sleep(for: Self.timerInterval)
            }
        }
    }

    func refresh(_ trigger: UsageRefreshTrigger) {
        for provider in visibility.providers where reading(for: provider).isDue(trigger, now: Date()) {
            readings[provider, default: UsageReading()].start(now: Date())
            Task {
                let result = await Self.read(provider)
                readings[provider, default: UsageReading()].finish(result, now: Date())
            }
        }
    }

    private nonisolated static func read(_ provider: UsageProvider) async -> Result<ProviderUsage, CodexBarUsageError> {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                let result = CodexBarLocator.find().map { CodexBarUsage(executable: $0).read(provider) }
                continuation.resume(returning: result ?? .failure(.cliNotFound))
            }
        }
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
