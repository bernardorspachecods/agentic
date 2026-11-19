import Foundation
import AgenticCore

/// The launcher against a real tmux, on a private socket that only these checks use. The user's
/// default server and its session `main` are never reached. Skipped when tmux is not installed.
func tmuxRealServerChecks() throws -> [Outcome] {
    guard let tmux = TmuxLocator.find() else {
        return [skipped("tmux real server checks", "tmux not found")]
    }
    return try withSandbox { base in
        try withPrivateTmux(tmux) { launcher, server in
            try realOpenChecks(launcher, server, base: base) + realSizeChecks(tmux, server, base: base)
        }
    }
}

/// A tmux server on its own socket with no user config. Its `keeper` session holds the server up;
/// the server is always killed on the same socket, even when a check fails.
private struct PrivateTmux {
    let tmux: URL
    let socket: String
    let environment: [String: String]
    private let runner = FoundationProcessRunner()

    /// One tmux call on this socket; a non-zero status is an error with stderr.
    func out(_ arguments: [String]) throws -> String {
        let result = try runner.run(tmux, arguments: ["-L", socket] + arguments, environment: environment)
        guard result.status == 0 else {
            throw CheckFailure(message: "tmux \(arguments.first ?? "") exited \(result.status): \(result.stderr)")
        }
        return result.stdout
    }

    /// Lines of a tmux output, trimmed, without empty lines.
    func lines(_ arguments: [String]) throws -> [String] {
        try out(arguments).split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
    }

    func windowIDs(_ session: String) throws -> [String] {
        try lines(["list-windows", "-t", "=\(session)", "-F", "#{window_id}"])
    }

    func panePath(_ window: String) throws -> String {
        try out(["display-message", "-p", "-t", window, "#{pane_current_path}"])
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func paneText(_ window: String) throws -> [String] {
        try lines(["capture-pane", "-p", "-t", window])
    }

    /// The window size of a session's current window, as tmux reports it: "<columns>x<rows>".
    func dimensions(_ session: String) throws -> String {
        try out(["display-message", "-p", "-t", "=\(session):", "#{window_width}x#{window_height}"])
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The server's `default-size` option: the size a session gets when none is given.
    func defaultSize() throws -> String {
        try out(["show-options", "-gv", "default-size"]).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func kill() {
        _ = try? runner.run(tmux, arguments: ["-L", socket, "kill-server"], environment: environment)
    }
}

struct CheckFailure: Error {
    let message: String
}

/// Starts the private server, runs `body` with a launcher for it, then always kills that server
/// and removes its socket file.
private func withPrivateTmux(
    _ tmux: URL,
    _ body: (TmuxLauncher, PrivateTmux) throws -> [Outcome]
) throws -> [Outcome] {
    let socket = "agentic-test-\(getpid())-\(UUID().uuidString.prefix(8).lowercased())"
    let environment = TmuxLauncher.childEnvironment(from: ProcessInfo.processInfo.environment)
    let server = PrivateTmux(tmux: tmux, socket: socket, environment: environment)
    let runner = FoundationProcessRunner()
    let start = try runner.run(
        tmux,
        arguments: ["-f", "/dev/null", "-L", socket, "new-session", "-d", "-s", "keeper"],
        environment: environment
    )
    guard start.status == 0 else {
        throw CheckFailure(message: "private tmux server did not start: \(start.stderr)")
    }
    let socketPath = try server.out(["display-message", "-p", "#{socket_path}"])
        .trimmingCharacters(in: .whitespacesAndNewlines)
    defer {
        server.kill()
        try? FileManager.default.removeItem(atPath: socketPath)
    }
    let launcher = TmuxLauncher(tmux: tmux, socket: socket, command: "echo agentic-launched")
    return try body(launcher, server)
}

/// Polls `check` for up to `seconds`; true as soon as it passes.
private func eventually(_ seconds: Double = 5, _ check: () throws -> Bool) rethrows -> Bool {
    let deadline = Date().addingTimeInterval(seconds)
    repeat {
        if try check() { return true }
        Thread.sleep(forTimeInterval: 0.1)
    } while Date() < deadline
    return false
}

private func realOpenChecks(_ launcher: TmuxLauncher, _ server: PrivateTmux, base: URL) throws -> [Outcome] {
    let firstSession = "agentic-alpha-000001"
    let tricky = base.appendingPathComponent("Dir with spaces; 'quotes' \"dq\"", isDirectory: true)
    try FileManager.default.createDirectory(at: tricky, withIntermediateDirectories: true)
    let resolvedTricky = tricky.resolvingSymlinksInPath().path

    // First open creates the session; the command is typed and runs in the new window.
    let created = try launcher.open(session: firstSession, directory: tricky.path)
    let firstWindows = try server.windowIDs(firstSession)
    let firstWindow = firstWindows.first ?? ""
    var outcomes = [
        expectEqual("tmux real: first open creates the session", created.kind, .createdSession),
        expect("tmux real: no client, so needsAttach", created.needsAttach, "a client was reported"),
        expectEqual("tmux real: the session exists on the private socket with one window",
                    firstWindows.count, 1),
    ]
    let commandRan = try eventually { try server.paneText(firstWindow).contains("agentic-launched") }
    outcomes.append(expect("tmux real: the typed command runs in the window", commandRan,
                           "agentic-launched never appeared as its own pane line"))
    let pathOK = try eventually { (try server.panePath(firstWindow)).resolvingPath() == resolvedTricky }
    outcomes.append(expect("tmux real: the first window starts in the directory (spaces, quotes, ;)", pathOK,
                           "pane path was \((try? server.panePath(firstWindow)) ?? "unknown")"))

    // Second open adds a window to the same session, in the same directory, and types there.
    let added = try launcher.open(session: firstSession, directory: tricky.path)
    let afterWindows = try server.windowIDs(firstSession)
    let newWindows = afterWindows.filter { !firstWindows.contains($0) }
    let newWindow = newWindows.first ?? ""
    outcomes += [
        expectEqual("tmux real: second open adds a window", added.kind, .addedWindow),
        expectEqual("tmux real: the session now has two windows", afterWindows.count, 2),
        expectEqual("tmux real: exactly one new window appeared", newWindows.count, 1),
    ]
    let newRan = try eventually { try server.paneText(newWindow).contains("agentic-launched") }
    let newPathOK = try eventually { (try server.panePath(newWindow)).resolvingPath() == resolvedTricky }
    outcomes.append(expect("tmux real: the command runs in the new window", newRan,
                           "agentic-launched never appeared in the new window"))
    outcomes.append(expect("tmux real: the new window starts in the directory", newPathOK,
                           "pane path was \((try? server.panePath(newWindow)) ?? "unknown")"))

    // Two sessions stay independent.
    let otherSession = "agentic-beta-000002"
    _ = try launcher.open(session: otherSession, directory: tricky.path)
    _ = try launcher.open(session: firstSession, directory: tricky.path)
    outcomes += [
        expectEqual("tmux real: another session is created with its own window",
                    try server.windowIDs(otherSession).count, 1),
        expectEqual("tmux real: the first session still has its three windows",
                    try server.windowIDs(firstSession).count, 3),
    ]
    return outcomes
}

/// The size option on the private server: a session created with a size reports it, one created
/// without a size reports tmux's default. Both sessions are detached; nothing is attached or resized.
private func realSizeChecks(_ tmux: URL, _ server: PrivateTmux, base: URL) throws -> [Outcome] {
    let size = TerminalSize.clamped(columns: 100, rows: 30)
    let sized = TmuxLauncher(tmux: tmux, socket: server.socket, command: "echo agentic-launched", size: size)
    let plain = TmuxLauncher(tmux: tmux, socket: server.socket, command: "echo agentic-launched")
    let directory = base.appendingPathComponent("sized dir", isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

    let sizedSession = "agentic-size-000003"
    let plainSession = "agentic-plain-000004"
    _ = try sized.open(session: sizedSession, directory: directory.path)
    _ = try plain.open(session: plainSession, directory: directory.path)
    let sizedDimensions = try server.dimensions(sizedSession)
    let plainDimensions = try server.dimensions(plainSession)
    let serverDefault = try server.defaultSize()
    return [
        expectEqual("tmux real size: a session created with a size reports that size",
                    sizedDimensions, "100x30"),
        expectEqual("tmux real size: a session created without a size reports tmux's default",
                    plainDimensions, serverDefault),
        expect("tmux real size: the default is not the custom size", plainDimensions != "100x30",
               "the plain session also reported 100x30"),
    ]
}

private extension String {
    /// The path with symbolic links resolved, so `/var` and `/private/var` compare equal.
    func resolvingPath() -> String {
        URL(fileURLWithPath: self).resolvingSymlinksInPath().path
    }
}
