import Foundation

public enum TmuxSessionName {
    public static func validate(_ session: String) throws {
        guard session.wholeMatch(of: /[a-z0-9]([a-z0-9-]{0,46}[a-z0-9])?/) != nil else {
            throw TmuxError.invalidSession(session)
        }
    }
}

public struct TmuxLauncher: Sendable {
    public let tmux: URL
    public let socket: String?
    let runner: any ProcessRunning

    public init(
        tmux: URL,
        socket: String? = nil,
        runner: any ProcessRunning = FoundationProcessRunner()
    ) {
        self.tmux = tmux
        self.socket = socket
        self.runner = runner
    }

    public func displayedPaneNumbers(session: String) throws -> [Int]? {
        try TmuxSessionName.validate(session)
        guard TmuxLocator.isRunnableFile(tmux) else { throw TmuxError.tmuxNotExecutable(tmux.path) }
        let target = "=\(session)"
        guard try hasSession(target), try !needsAttach(target) else { return nil }
        let panes = try call("list-panes", ["-s", "-t", target, "-F", "#{pane_id}"])
        let numbers = Self.parsePaneNumbers(panes.stdout)
        return numbers.isEmpty ? nil : numbers
    }

    public static func parsePaneNumbers(_ text: String) -> [Int] {
        var seen = Set<Int>()
        return text.split(whereSeparator: \.isNewline).compactMap { line in
            let word = line.trimmingCharacters(in: .whitespaces)
            guard word.wholeMatch(of: /%[0-9]+/) != nil, let number = Int(word.dropFirst()),
                  seen.insert(number).inserted else { return nil }
            return number
        }
    }

    public static func childEnvironment(from base: [String: String]) -> [String: String] {
        var environment = base
        environment.removeValue(forKey: "TMUX")
        return environment
    }

    private func hasSession(_ target: String) throws -> Bool {
        let result = try run(["has-session", "-t", target])
        switch result.status {
        case 0: return true
        case 1: return false
        default: throw TmuxError.commandFailed(step: "has-session", status: result.status, stderr: result.stderr)
        }
    }

    private func needsAttach(_ target: String) throws -> Bool {
        let clients = try call("list-clients", ["-t", target, "-F", "#{client_name}"])
        return clients.stdout.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func call(_ step: String, _ arguments: [String]) throws -> ProcessResult {
        let result = try run([step] + arguments)
        guard result.status == 0 else {
            throw TmuxError.commandFailed(step: step, status: result.status, stderr: result.stderr)
        }
        return result
    }

    private func run(_ arguments: [String]) throws -> ProcessResult {
        let prefix = socket.map { ["-L", $0] } ?? []
        do {
            return try runner.run(
                tmux,
                arguments: prefix + arguments,
                environment: Self.childEnvironment(from: ProcessInfo.processInfo.environment)
            )
        } catch {
            throw TmuxError.tmuxNotExecutable(tmux.path)
        }
    }
}
