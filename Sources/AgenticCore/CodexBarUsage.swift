import Foundation

public enum CodexBarUsageError: Error, Equatable, Sendable {
    case cliNotFound
    case commandFailed(status: Int32, stderr: String)
    case timedOut
    case unrecognizedFormat
    case noKnownProvider
}

public struct CodexBarUsage: Sendable {
    public static let arguments = ["usage", "--provider", "both", "--json"]
    // ext: CodexBar keeps only the last `--provider`, so Antigravity needs a call of its own.
    public static let antigravityArguments = ["usage", "--provider", "antigravity", "--json"]
    public static let maxStderrLength = 200

    public let executable: URL
    public let timeout: TimeInterval
    let runner: any ProcessRunning
    let now: @Sendable () -> Date

    public init(
        executable: URL,
        runner: any ProcessRunning = FoundationProcessRunner(),
        timeout: TimeInterval = 20,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.executable = executable
        self.runner = runner
        self.timeout = timeout
        self.now = now
    }

    public func fetch(includingAntigravity: Bool) throws -> UsageSnapshot {
        let main = try fetch()
        guard includingAntigravity else { return main }
        let extra = antigravity()
        return UsageSnapshot(
            providers: main.providers.filter { $0.provider != .antigravity } + extra.providers,
            failedProviders: main.failedProviders + extra.failed,
            fetchedAt: main.fetchedAt
        )
    }

    private func antigravity() -> (providers: [ProviderUsage], failed: [UsageProvider]) {
        guard let result = try? runner.run(
            executable, arguments: Self.antigravityArguments,
            environment: ProcessInfo.processInfo.environment, timeout: timeout
        ), let providers = Self.partialProviders(result.stdout) else { return ([], [.antigravity]) }
        let read = providers.filter { $0.provider == .antigravity }.map { $0.withEstimatedPace(now: now()) }
        return (read, [.antigravity])
    }

    public func fetch() throws -> UsageSnapshot {
        guard ExecutableFile.isRunnable(executable) else { throw CodexBarUsageError.cliNotFound }
        let result: ProcessResult
        do {
            result = try runner.run(
                executable,
                arguments: Self.arguments,
                environment: ProcessInfo.processInfo.environment,
                timeout: timeout
            )
        } catch is ProcessTimedOut {
            throw CodexBarUsageError.timedOut
        } catch {
            throw CodexBarUsageError.cliNotFound
        }
        let output = Data(result.stdout.utf8)
        guard result.status == 0 else {
            if let providers = Self.partialProviders(result.stdout) {
                return snapshot(providers, output)
            }
            throw CodexBarUsageError.commandFailed(status: result.status, stderr: Self.bounded(result.stderr))
        }
        return snapshot(try UsageParser.parse(output), output)
    }

    private func snapshot(_ providers: [ProviderUsage], _ output: Data) -> UsageSnapshot {
        UsageSnapshot(providers: providers, failedProviders: UsageParser.failedProviders(output), fetchedAt: now())
    }

    static func partialProviders(_ stdout: String) -> [ProviderUsage]? {
        guard let providers = try? UsageParser.parse(Data(stdout.utf8)), !providers.isEmpty else { return nil }
        return providers
    }

    static func bounded(_ text: String) -> String {
        String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxStderrLength))
    }
}

public enum CodexBarLocator {
    public static let candidates = [
        "/opt/homebrew/bin/codexbar",
        "/usr/local/bin/codexbar",
        "/Applications/CodexBar.app/Contents/Helpers/CodexBarCLI",
    ]

    public static func find(candidates: [String] = candidates) -> URL? {
        ExecutableFile.first(in: candidates)
    }
}
