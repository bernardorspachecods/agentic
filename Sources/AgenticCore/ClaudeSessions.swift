import Foundation

public struct ClaudeSessions: Sendable {
    public static let arguments = ["agents", "--json", "--all"]
    public let timeout: TimeInterval
    let locate: @Sendable () -> URL?
    let runner: any ProcessRunning
    let path: @Sendable () -> String
    let environment: @Sendable () -> [String: String]

    public init(
        locate: @escaping @Sendable () -> URL? = { Self.findExecutable() },
        runner: any ProcessRunning = FoundationProcessRunner(), timeout: TimeInterval = 5,
        path: @escaping @Sendable () -> String = { LoginShellPath.value },
        environment: @escaping @Sendable () -> [String: String] = { ProcessInfo.processInfo.environment }
    ) {
        self.locate = locate
        self.runner = runner
        self.timeout = timeout
        self.path = path
        self.environment = environment
    }

    public func busyCount() throws -> Int {
        guard let rows = try JSONSerialization.jsonObject(with: try output()) as? [Any] else {
            throw ClaudeSessionsError.unrecognizedFormat
        }
        return rows.filter { ($0 as? [String: Any])?["status"] as? String == "busy" }.count
    }

    public func busyCountInBackground() async -> Int {
        let sessions = self
        return await Task.detached(priority: .utility) {
            (try? sessions.busyCount()) ?? 0
        }.value
    }

    private func output() throws -> Data {
        guard let executable = locate(), ExecutableFile.isRunnable(executable) else {
            throw ClaudeSessionsError.cliNotFound
        }
        var env = environment()
        env["PATH"] = path()
        env.removeValue(forKey: "TMUX")
        env.removeValue(forKey: "TMUX_PANE")
        let result: ProcessResult
        do {
            result = try runner.run(executable, arguments: Self.arguments, environment: env, timeout: timeout)
        } catch is ProcessTimedOut {
            throw ClaudeSessionsError.timedOut
        } catch {
            throw ClaudeSessionsError.cliNotFound
        }
        guard result.status == 0 else { throw ClaudeSessionsError.commandFailed }
        return Data(result.stdout.utf8)
    }

    public static func findExecutable(path: String = LoginShellPath.value) -> URL? {
        let candidates = path.split(separator: ":").map { directory in
            URL(fileURLWithPath: String(directory), isDirectory: true).appendingPathComponent("claude").path
        }
        return ExecutableFile.first(in: candidates)
    }
}

public enum ClaudeSessionsError: Error, Equatable, Sendable {
    case cliNotFound
    case commandFailed
    case timedOut
    case unrecognizedFormat
}
