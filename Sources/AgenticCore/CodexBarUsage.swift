import Foundation

/// The typed errors of reading usage through the CodexBar command line.
public enum CodexBarUsageError: Error, Equatable, Sendable {
    /// The executable is missing, not runnable, or could not be started.
    case cliNotFound
    /// The command exited with a non-zero status. `stderr` is trimmed and cut to a bounded length.
    case commandFailed(status: Int32, stderr: String)
    /// The command did not finish in time; it was terminated.
    case timedOut
    /// The output is not a JSON array.
    case unrecognizedFormat
    /// The output is an array with elements, and none is a Claude or Codex entry.
    case noKnownProvider
}

/// Reads the user's Claude and Codex usage by running the CodexBar command line. The CodexBar app
/// keeps the credentials; Agentic reads only what the command prints. The command is run with
/// exactly `CodexBarUsage.arguments`, through `runner`, and never through a shell.
public struct CodexBarUsage: Sendable {
    public static let arguments = ["usage", "--provider", "both", "--json"]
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

    /// Runs the command and parses its output. Refusals happen before the process starts.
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

    /// CodexBar exits non-zero when any one provider fails (for example an expired Codex login),
    /// yet still prints the providers that succeeded. Those are kept; nil when none is usable.
    static func partialProviders(_ stdout: String) -> [ProviderUsage]? {
        guard let providers = try? UsageParser.parse(Data(stdout.utf8)), !providers.isEmpty else { return nil }
        return providers
    }

    static func bounded(_ text: String) -> String {
        String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxStderrLength))
    }
}

/// Finds the CodexBar command line. A GUI app does not inherit the shell's PATH, so the usual
/// locations, including the one inside the CodexBar app, are listed explicitly.
public enum CodexBarLocator {
    public static let candidates = [
        "/opt/homebrew/bin/codexbar",
        "/usr/local/bin/codexbar",
        "/Applications/CodexBar.app/Contents/Helpers/CodexBarCLI",
    ]

    /// The first candidate that is runnable, or nil when none is.
    public static func find(candidates: [String] = candidates) -> URL? {
        ExecutableFile.first(in: candidates)
    }
}
