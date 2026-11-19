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

/// What `openTaskWindow` made: the id of the new window (`@12`) and whether no client displays
/// the session, so the caller must attach it, as `TmuxLauncher.Outcome.needsAttach` does.
public struct TaskWindowOutcome: Equatable, Sendable {
    public let windowID: String
    public let needsAttach: Bool

    public init(windowID: String, needsAttach: Bool) {
        self.windowID = windowID
        self.needsAttach = needsAttach
    }
}

/// Opens `claude` for one repo inside a tmux session dedicated to that repo. Every tmux call is
/// an argument array sent through `runner`. The launcher runs only `has-session`, `new-session`,
/// `new-window`, `send-keys`, `list-clients` and the read-only `list-panes`: it never kills,
/// detaches or attaches anything, and it never touches a session it was not asked to open.
/// `new-session` and `new-window` carry the task window's name and environment (`-n`, `-e`); only
/// `new-session` carries a size.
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
            try typeCommand(into: windowID, command)
            return Outcome(kind: .addedWindow, needsAttach: try needsAttach(target))
        }
        _ = try call("new-session", ["-d", "-s", session, "-c", directory] + sessionSizeArguments)
        try typeCommand(into: "\(target):", command)
        return Outcome(kind: .createdSession, needsAttach: try needsAttach(target))
    }

    /// Opens the window of one task in the repo's session: a new window in the existing session, or
    /// a new session when none exists. The window is named `windowName` (see `taskWindowName`), gets
    /// `environment` (sorted by name, as `-e K=V`), starts in `directory`, and `command` is typed into
    /// it exactly as `open` types its command. Refusals happen before any process starts.
    public func openTaskWindow(
        session: String, directory: String, windowName: String,
        environment: [String: String], command: String
    ) throws -> TaskWindowOutcome {
        try TmuxSessionName.validate(session)
        try Self.requireDirectory(directory)
        let variables = try Self.environmentArguments(environment)
        guard !command.hasLineBreakOrNUL else { throw TaskWindowError.unsafeText("command") }
        guard TmuxLocator.isRunnableFile(tmux) else { throw TmuxError.tmuxNotExecutable(tmux.path) }
        let name = Self.taskWindowName(windowName)
        let format = ["-P", "-F", "#{window_id}"]
        let target = "=\(session)"
        let windowID: String
        if try hasSession(target) {
            let output = try call("new-window", ["-t", "\(target):", "-c", directory, "-n", name] + variables + format)
            windowID = try Self.windowIDOutput(output, step: "new-window")
        } else {
            let output = try call(
                "new-session",
                ["-d", "-s", session, "-c", directory, "-n", name] + sessionSizeArguments + variables + format
            )
            windowID = try Self.windowIDOutput(output, step: "new-session")
        }
        try typeCommand(into: windowID, command)
        return TaskWindowOutcome(windowID: windowID, needsAttach: try needsAttach(target))
    }

    /// The pane numbers of one window (`@12`), from `list-panes -t <window>`. Read only. A window id
    /// that is not `@` followed by digits is refused before any process starts.
    public func paneNumbers(window: String) throws -> [Int] {
        guard window.wholeMatch(of: /@[0-9]+/) != nil else { throw TaskWindowError.invalidWindow(window) }
        guard TmuxLocator.isRunnableFile(tmux) else { throw TmuxError.tmuxNotExecutable(tmux.path) }
        let panes = try call("list-panes", ["-t", window, "-F", "#{pane_id}"])
        return Self.parsePaneNumbers(panes.stdout)
    }

    /// The name of a task window: line breaks, NUL and tabs become spaces, the text is cut to 30
    /// characters and trimmed, and an empty result is `task`.
    static func taskWindowName(_ raw: String) -> String {
        let flat = String(raw.map { ($0.isNewline || $0 == "\0" || $0 == "\t") ? " " : $0 })
        let cut = String(flat.trimmingCharacters(in: .whitespaces).prefix(30))
            .trimmingCharacters(in: .whitespaces)
        return cut.isEmpty ? "task" : cut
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

    /// Types the text literally, then presses Enter. The shell stays alive after `claude` exits.
    private func typeCommand(into target: String, _ text: String) throws {
        _ = try call("send-keys", ["-t", target, "-l", text])
        _ = try call("send-keys", ["-t", target, "Enter"])
    }

    /// The window id a `new-window` or `new-session` call printed with `-P -F #{window_id}`.
    private static func windowIDOutput(_ result: ProcessResult, step: String) throws -> String {
        let windowID = result.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        guard windowID.wholeMatch(of: /@[0-9]+/) != nil else {
            throw TmuxError.unexpectedOutput(step: step, stdout: windowID)
        }
        return windowID
    }

    /// `-e NAME=value` for each variable, sorted by name. A name must be `[A-Z_][A-Z0-9_]*`; a value
    /// may not contain a line break or NUL.
    private static func environmentArguments(_ environment: [String: String]) throws -> [String] {
        var arguments = [String]()
        for key in environment.keys.sorted() {
            guard key.wholeMatch(of: /[A-Z_][A-Z0-9_]*/) != nil else {
                throw TaskWindowError.invalidEnvironmentName(key)
            }
            let value = environment[key] ?? ""
            guard !value.hasLineBreakOrNUL else { throw TaskWindowError.unsafeText(key) }
            arguments += ["-e", "\(key)=\(value)"]
        }
        return arguments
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

private extension String {
    /// True when the text has a line break or a NUL, which a tmux argument must never carry.
    var hasLineBreakOrNUL: Bool {
        contains { $0.isNewline || $0 == "\0" }
    }
}
