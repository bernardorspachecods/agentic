import Foundation

/// The one definition of a tmux session name the app uses, shared by the pane queries and the iTerm text.
/// A name is a `bkf` session name: `a-z`, `0-9` and `-`, starting and ending with a letter or digit, at most 48
/// characters. Anything else (a space, a colon, a quote, a leading dash, upper case) is refused.
public enum TmuxSessionName {
    public static func validate(_ session: String) throws {
        guard session.wholeMatch(of: /[a-z0-9]([a-z0-9-]{0,46}[a-z0-9])?/) != nil else {
            throw TmuxError.invalidSession(session)
        }
    }
}

/// Reads tmux for the app: the pane numbers of a window and of a session, and the windows that exist now.
/// The app never creates, types into, attaches or kills a session through tmux; `bkf` does that. Every tmux
/// call is an argument array sent through `runner`, and it runs only `has-session`, `list-clients`, `list-panes`
/// the read-only `list-windows`, `display-message -p` and `capture-pane -p`.
public struct TmuxLauncher: Sendable {
    public let tmux: URL
    /// When set, every tmux call gets `-L <socket>`. Nil uses tmux's default server.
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

    /// The pane numbers of one window (`@12`), from `list-panes -t <window>`. Read only. A window id
    /// that is not `@` followed by digits is refused before any process starts.
    public func paneNumbers(window: String) throws -> [Int] {
        guard window.wholeMatch(of: /@[0-9]+/) != nil else { throw TaskWindowError.invalidWindow(window) }
        guard TmuxLocator.isRunnableFile(tmux) else { throw TmuxError.tmuxNotExecutable(tmux.path) }
        let panes = try call("list-panes", ["-t", window, "-F", "#{pane_id}"])
        return Self.parsePaneNumbers(panes.stdout)
    }

    /// The pane numbers (the digits of `%36`) of the repo's session when it already exists and a client
    /// displays it, so the caller can bring the window that shows those panes forward before a new window
    /// is added. Nil when the session does not exist, no client displays it (the caller will attach) or it
    /// has no panes. It only reads: `has-session`, `list-clients` and `list-panes`.
    public func displayedPaneNumbers(session: String) throws -> [Int]? {
        try TmuxSessionName.validate(session)
        guard TmuxLocator.isRunnableFile(tmux) else { throw TmuxError.tmuxNotExecutable(tmux.path) }
        let target = "=\(session)"
        guard try hasSession(target), try !needsAttach(target) else { return nil }
        let panes = try call("list-panes", ["-s", "-t", target, "-F", "#{pane_id}"])
        let numbers = Self.parsePaneNumbers(panes.stdout)
        return numbers.isEmpty ? nil : numbers
    }

    /// Every window of every session on the server, from one `list-windows -a`. Read only. A server that is not
    /// running has no windows, so that answer is an empty list, not an error.
    public func liveWindows() throws -> [LiveTmuxWindow] {
        guard TmuxLocator.isRunnableFile(tmux) else { throw TmuxError.tmuxNotExecutable(tmux.path) }
        let result = try run(["list-windows", "-a", "-F", "#{window_id} #{session_name}"])
        if result.status == 1, Self.isNoServer(result.stderr) { return [] }
        guard result.status == 0 else {
            throw TmuxError.commandFailed(step: "list-windows", status: result.status, stderr: result.stderr)
        }
        return Self.parseWindows(result.stdout)
    }

    /// The visible plain text of one window's active pane (`capture-pane -p`, no escapes) and its width
    /// (`display-message -p`), as a `PanePreview`. Read only: nothing is selected, resized or sent. The target is
    /// `<session>:<window>` when the session name is known, else the window id. A window id that is not `@` followed
    /// by digits is refused before any process starts.
    public func capturePane(window: String, session: String?, maxLines: Int = PanePreview.defaultMaxLines) throws -> PanePreview {
        guard window.wholeMatch(of: /@[0-9]+/) != nil else { throw TaskWindowError.invalidWindow(window) }
        if let session { try TmuxSessionName.validate(session) }
        guard TmuxLocator.isRunnableFile(tmux) else { throw TmuxError.tmuxNotExecutable(tmux.path) }
        let target = session.map { "\($0):\(window)" } ?? window
        let width = try call("display-message", ["-p", "-t", target, "#{pane_width}"])
        let text = try call("capture-pane", ["-p", "-t", target])
        return PanePreview.build(text: text.stdout, widthText: width.stdout, maxLines: maxLines)
    }

    /// The windows in `list-windows -F "#{window_id} #{session_name}"` lines: the id is the first word, and the
    /// session name is the rest of the line. A line without an id that starts with `@` is ignored.
    public static func parseWindows(_ text: String) -> [LiveTmuxWindow] {
        text.split(whereSeparator: \.isNewline).compactMap { line in
            let parts = line.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: false)
            guard let first = parts.first, first.wholeMatch(of: /@[0-9]+/) != nil, parts.count == 2 else { return nil }
            return LiveTmuxWindow(id: String(first), session: String(parts[1]))
        }
    }

    /// True when tmux says there is no server to ask, which is how an idle machine answers `list-windows`.
    static func isNoServer(_ stderr: String) -> Bool {
        stderr.contains("no server running") || stderr.contains("error connecting to")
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

    private func needsAttach(_ target: String) throws -> Bool {
        let clients = try call("list-clients", ["-t", target, "-F", "#{client_name}"])
        return clients.stdout.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// A tmux call whose non-zero status is a failure.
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
