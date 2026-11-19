import Foundation

/// The one definition of a tmux session name the app creates: `agentic-` followed by `a-z`,
/// `0-9` and `-` (the shape `Repo.sessionName` produces). Used by the launcher and the iTerm text.
public enum TmuxSessionName {
    public static func validate(_ session: String) throws {
        guard session.wholeMatch(of: /agentic-[a-z0-9-]+/) != nil else {
            throw TmuxError.invalidSession(session)
        }
    }
}

/// Opens `claude` for one repo inside a tmux session dedicated to that repo. Every tmux call is
/// an argument array sent through `runner`. The launcher runs only `has-session`, `new-session`,
/// `new-window`, `send-keys`, `list-clients` and the read-only `list-panes`: it never kills,
/// detaches or attaches anything, and it never touches a session it was not asked to open.
public struct TmuxLauncher: Sendable {
    /// `kind` says whether the session was new or a window was added to it. `needsAttach` is
    /// true when no client displays the session, so the caller must open a window attached to it.
    public struct Outcome: Equatable, Sendable {
        public enum Kind: Equatable, Sendable {
            case createdSession
            case addedWindow
        }

        public let kind: Kind
        public let needsAttach: Bool

        public init(kind: Kind, needsAttach: Bool) {
            self.kind = kind
            self.needsAttach = needsAttach
        }
    }

    public let tmux: URL
    /// When set, every tmux call gets `-L <socket>`. Nil uses tmux's default server.
    public let socket: String?
    /// Typed into each new window. The user's text is never typed; only this value is.
    public let command: String
    /// Used only when a session is created, as `-x`/`-y`. Nil leaves tmux's own default size.
    public let size: TerminalSize?
    let runner: any ProcessRunning

    public init(
        tmux: URL,
        socket: String? = nil,
        command: String = "claude",
        size: TerminalSize? = nil,
        runner: any ProcessRunning = FoundationProcessRunner()
    ) {
        self.tmux = tmux
        self.socket = socket
        self.command = command
        self.size = size
        self.runner = runner
    }

    /// Opens the session for `directory`: a new session when none exists, otherwise a new window
    /// in the existing session. All refusals happen before any process starts.
    public func open(session: String, directory: String) throws -> Outcome {
        try TmuxSessionName.validate(session)
        try Self.requireDirectory(directory)
        guard TmuxLocator.isRunnableFile(tmux) else { throw TmuxError.tmuxNotExecutable(tmux.path) }
        let target = "=\(session)"
        if try hasSession(target) {
            let windowID = try call("new-window", ["-t", "\(target):", "-c", directory, "-P", "-F", "#{window_id}"])
                .stdout.trimmingCharacters(in: .whitespacesAndNewlines)
            guard windowID.wholeMatch(of: /@[0-9]+/) != nil else {
                throw TmuxError.unexpectedOutput(step: "new-window", stdout: windowID)
            }
            try typeCommand(into: windowID)
            return Outcome(kind: .addedWindow, needsAttach: try needsAttach(target))
        }
        _ = try call("new-session", ["-d", "-s", session, "-c", directory] + sessionSizeArguments)
        try typeCommand(into: "\(target):")
        return Outcome(kind: .createdSession, needsAttach: try needsAttach(target))
    }

    /// Asked before `open`: the pane numbers (the digits of `%36`) of the repo's session when it
    /// already exists and a client displays it, so the caller can bring the window that shows
    /// those panes forward before a new window is added. Nil when the session does not exist, no
    /// client displays it (the caller will attach) or it has no panes. It only reads: `has-session`,
    /// `list-clients` (the same `needsAttach` answer `open` gives) and `list-panes`.
    public func displayedPaneNumbers(session: String) throws -> [Int]? {
        try TmuxSessionName.validate(session)
        guard TmuxLocator.isRunnableFile(tmux) else { throw TmuxError.tmuxNotExecutable(tmux.path) }
        let target = "=\(session)"
        guard try hasSession(target), try !needsAttach(target) else { return nil }
        let panes = try call("list-panes", ["-s", "-t", target, "-F", "#{pane_id}"])
        let numbers = Self.parsePaneNumbers(panes.stdout)
        return numbers.isEmpty ? nil : numbers
    }

    /// The pane numbers in tmux's `#{pane_id}` lines (`%36` is 36). Lines that are not a `%` and
    /// digits are ignored; each number appears once, in order.
    public static func parsePaneNumbers(_ text: String) -> [Int] {
        var seen = Set<Int>()
        return text.split(whereSeparator: \.isNewline).compactMap { line in
            let word = line.trimmingCharacters(in: .whitespaces)
            guard word.wholeMatch(of: /%[0-9]+/) != nil, let number = Int(word.dropFirst()),
                  seen.insert(number).inserted else { return nil }
            return number
        }
    }

    /// The environment a tmux call gets: the given one without `TMUX`, so tmux cannot pick up the
    /// caller's own server from that variable.
    public static func childEnvironment(from base: [String: String]) -> [String: String] {
        var environment = base
        environment.removeValue(forKey: "TMUX")
        return environment
    }

    // MARK: - Private

    private static func requireDirectory(_ path: String) throws {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory), isDirectory.boolValue else {
            throw TmuxError.directoryNotFound(path)
        }
    }

    /// `has-session` exits 0 when the session exists and 1 when it does not. Any other status
    /// is a failure.
    private func hasSession(_ target: String) throws -> Bool {
        let result = try run(["has-session", "-t", target])
        switch result.status {
        case 0: return true
        case 1: return false
        default: throw TmuxError.commandFailed(step: "has-session", status: result.status, stderr: result.stderr)
        }
    }

    /// `-x`/`-y` for a new session only. Nothing else in the launcher ever carries a size.
    private var sessionSizeArguments: [String] {
        guard let size else { return [] }
        return ["-x", String(size.columns), "-y", String(size.rows)]
    }

    private func needsAttach(_ target: String) throws -> Bool {
        let clients = try call("list-clients", ["-t", target, "-F", "#{client_name}"])
        return clients.stdout.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Types the command literally, then presses Enter. The shell stays alive after `claude` exits.
    private func typeCommand(into target: String) throws {
        _ = try call("send-keys", ["-t", target, "-l", command])
        _ = try call("send-keys", ["-t", target, "Enter"])
    }

    /// A tmux call whose non-zero status is a failure.
    @discardableResult
    private func call(_ step: String, _ arguments: [String]) throws -> ProcessResult {
        let result = try run([step] + arguments)
        guard result.status == 0 else {
            throw TmuxError.commandFailed(step: step, status: result.status, stderr: result.stderr)
        }
        return result
    }

    /// Runs tmux with the socket prefix. A failure to start the process is `tmuxNotExecutable`.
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
