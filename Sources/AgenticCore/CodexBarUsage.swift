import Foundation

public enum CodexBarUsageError: Error, Equatable, Sendable {
    case cliNotFound
    case commandFailed(status: Int32)
    case timedOut
    case unrecognizedFormat
    case notConfigured
    case providerFailed
}

public struct CodexBarUsage: Sendable {
    public let executable: URL
    public let timeout: TimeInterval
    let runner: any ProcessRunning

    public init(
        executable: URL,
        runner: any ProcessRunning = FoundationProcessRunner(),
        timeout: TimeInterval = 60
    ) {
        self.executable = executable
        self.runner = runner
        self.timeout = timeout
    }

    public static func arguments(for provider: UsageProvider) -> [String] {
        ["usage", "--provider", provider.rawValue, "--json"]
    }

    public func read(_ provider: UsageProvider) -> Result<ProviderUsage, CodexBarUsageError> {
        guard ExecutableFile.isRunnable(executable) else { return .failure(.cliNotFound) }
        let result: ProcessResult
        do {
            result = try runner.run(
                executable,
                arguments: Self.arguments(for: provider),
                environment: ProcessInfo.processInfo.environment,
                timeout: timeout
            )
        } catch is ProcessTimedOut {
            return .failure(.timedOut)
        } catch {
            return .failure(.cliNotFound)
        }
        let parsed = UsageParser.parse(Data(result.stdout.utf8), provider: provider)
        if parsed == .failure(.unrecognizedFormat), result.status != 0 {
            return .failure(.commandFailed(status: result.status))
        }
        return parsed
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
