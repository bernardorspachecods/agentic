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
        guard result.status == 0 else {
            throw CodexBarUsageError.commandFailed(status: result.status, stderr: Self.bounded(result.stderr))
        }
        let providers = try UsageParser.parse(Data(result.stdout.utf8))
        return UsageSnapshot(providers: providers, fetchedAt: now())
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
