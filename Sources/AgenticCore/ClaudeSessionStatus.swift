import Foundation

public enum ClaudeSessionStatus: String, Decodable, Equatable, Sendable {
    case busy
    case waiting
    case idle
}

public struct ClaudeSessionStatuses: Sendable {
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

    public func fetch() throws -> [String: ClaudeSessionStatus] {
        try Self.parse(try output())
    }

    public func busyCount() throws -> Int {
        try Self.rows(try output()).filter { ($0 as? [String: Any])?["status"] as? String == "busy" }.count
    }

    private func output() throws -> Data {
        guard let executable = locate(), ExecutableFile.isRunnable(executable) else {
            throw ClaudeSessionStatusError.cliNotFound
        }
        var env = environment()
        env["PATH"] = path()
        env.removeValue(forKey: "TMUX")
        env.removeValue(forKey: "TMUX_PANE")
        let result: ProcessResult
        do {
            result = try runner.run(executable, arguments: Self.arguments, environment: env, timeout: timeout)
        } catch is ProcessTimedOut {
            throw ClaudeSessionStatusError.timedOut
        } catch {
            throw ClaudeSessionStatusError.cliNotFound
        }
        guard result.status == 0 else { throw ClaudeSessionStatusError.commandFailed }
        return Data(result.stdout.utf8)
    }

    public static func findExecutable(path: String = LoginShellPath.value) -> URL? {
        let candidates = path.split(separator: ":").map { directory in
            URL(fileURLWithPath: String(directory), isDirectory: true).appendingPathComponent("claude").path
        }
        return ExecutableFile.first(in: candidates)
    }

    public static func parse(_ data: Data) throws -> [String: ClaudeSessionStatus] {
        let rows = try rows(data)
        var found: [String: ClaudeSessionStatus] = [:]
        var seen = Set<String>()
        var ambiguous = Set<String>()
        for value in rows {
            guard let row = value as? [String: Any], row["kind"] as? String == "interactive",
                  let id = row["sessionId"] as? String,
                  let canonical = UUID(uuidString: id)?.uuidString.lowercased() else { continue }
            if !seen.insert(canonical).inserted { ambiguous.insert(canonical); continue }
            if let raw = row["status"] as? String, let status = ClaudeSessionStatus(rawValue: raw) {
                found[canonical] = status
            }
        }
        for id in ambiguous { found.removeValue(forKey: id) }
        return found
    }

    private static func rows(_ data: Data) throws -> [Any] {
        guard let rows = try JSONSerialization.jsonObject(with: data) as? [Any] else {
            throw ClaudeSessionStatusError.unrecognizedFormat
        }
        return rows
    }
}

public enum ClaudeSessionStatusError: Error, Equatable, Sendable {
    case cliNotFound
    case commandFailed
    case timedOut
    case unrecognizedFormat
}
