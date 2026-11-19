import Foundation
import AgenticCore

/// `TmuxLauncher.openTaskWindow` and `paneNumbers(window:)` against a recording runner: the exact
/// calls and their order, the size on a new session only, every refusal before a process starts,
/// the window name rule, and the typed failures. No tmux server is contacted.
func tmuxTaskWindowChecks() throws -> [Outcome] {
    try withSandbox { base in
        let folder = base.appendingPathComponent("Meu Projeto", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return taskWindowOutcomes(directory: folder.path)
    }
}

private func taskWindowOutcomes(directory: String) -> [Outcome] {
    let socket = "agentic-check-sock"
    let session = "agentic-meu-projeto-3f2a9c"
    let environment = ["AGENTIC_TASK": "t20261119-103000-3f2a", "AGENTIC_TASKS_DIR": "/x/tasks"]
    let command = "claude --model 'opus' \"$(cat '/x/tasks/t.prompt.md')\""
    let size = TerminalSize.resolved(columns: 100, rows: 30)
    let variables = ["-e", "AGENTIC_TASK=t20261119-103000-3f2a", "-e", "AGENTIC_TASKS_DIR=/x/tasks"]
    var outcomes = [Outcome]()

    // Existing session: has-session says present, so new-window gets the name and the variables,
    // no size, and the command goes to the window id it printed.
    let existing = RecordingRunner { arguments in
        switch tmuxSubcommand(arguments) {
        case "new-window": return ProcessResult(status: 0, stdout: "@7\n", stderr: "")
        case "list-clients": return ProcessResult(status: 0, stdout: "/dev/ttys001\n", stderr: "")
        default: return ProcessResult(status: 0, stdout: "", stderr: "")
        }
    }
    let added = try? TmuxLauncher(tmux: fakeTmuxURL, socket: socket, size: size, runner: existing).openTaskWindow(
        session: session, directory: directory, windowName: "Fix login", environment: environment, command: command
    )
    outcomes.append(expectEqual("task window existing: window id is the one printed", added?.windowID, "@7"))
    outcomes.append(expectEqual("task window existing: a client means no attach", added?.needsAttach, false))
    outcomes.append(expectEqual("task window existing: exact call sequence", existing.calls.map(\.arguments), [
        ["-L", socket, "has-session", "-t", "=\(session)"],
        ["-L", socket, "new-window", "-t", "=\(session):", "-c", directory, "-n", "Fix login"] + variables
            + ["-P", "-F", "#{window_id}"],
        ["-L", socket, "send-keys", "-t", "@7", "-l", command],
        ["-L", socket, "send-keys", "-t", "@7", "Enter"],
        ["-L", socket, "list-clients", "-t", "=\(session)", "-F", "#{client_name}"],
    ]))
    outcomes.append(expect("task window existing: new-window never carries a size",
                           !existing.calls.contains { $0.arguments.contains("-x") || $0.arguments.contains("-y") },
                           "a call carried -x or -y"))

    // New session: has-session says absent, so new-session carries the size, the name and the
    // variables; the command goes to the first window id it printed.
    let created = RecordingRunner { arguments in
        switch tmuxSubcommand(arguments) {
        case "has-session": return ProcessResult(status: 1, stdout: "", stderr: "can't find session")
        case "new-session": return ProcessResult(status: 0, stdout: "@3\n", stderr: "")
        default: return ProcessResult(status: 0, stdout: "", stderr: "")
        }
    }
    let fresh = try? TmuxLauncher(tmux: fakeTmuxURL, socket: socket, size: size, runner: created).openTaskWindow(
        session: session, directory: directory, windowName: "Fix login", environment: environment, command: command
    )
    outcomes.append(expectEqual("task window new: window id is the one printed", fresh?.windowID, "@3"))
    outcomes.append(expectEqual("task window new: no client means needsAttach", fresh?.needsAttach, true))
    outcomes.append(expectEqual("task window new: exact call sequence with size", created.calls.map(\.arguments), [
        ["-L", socket, "has-session", "-t", "=\(session)"],
        ["-L", socket, "new-session", "-d", "-s", session, "-c", directory, "-n", "Fix login",
         "-x", "100", "-y", "30"] + variables + ["-P", "-F", "#{window_id}"],
        ["-L", socket, "send-keys", "-t", "@3", "-l", command],
        ["-L", socket, "send-keys", "-t", "@3", "Enter"],
        ["-L", socket, "list-clients", "-t", "=\(session)", "-F", "#{client_name}"],
    ]))

    // Without a size, new-session carries no -x or -y.
    let plain = RecordingRunner { arguments in
        tmuxSubcommand(arguments) == "has-session"
            ? ProcessResult(status: 1, stdout: "", stderr: "")
            : ProcessResult(status: 0, stdout: "@4\n", stderr: "")
    }
    _ = try? TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: plain).openTaskWindow(
        session: session, directory: directory, windowName: "Fix login", environment: [:], command: command
    )
    outcomes.append(expect("task window new: no size without a size",
                           !(plain.calls.first { tmuxSubcommand($0.arguments) == "new-session" }?.arguments
                               .contains("-x") ?? true),
                           "new-session carried -x without a size"))

    outcomes += refusalOutcomes(socket: socket, directory: directory)
    outcomes += windowNameOutcomes(socket: socket, directory: directory)
    outcomes += failureOutcomes(socket: socket, session: session, directory: directory)
    outcomes += paneNumberOutcomes(socket: socket)
    outcomes.append(expect("task window: the recorded calls use only the launcher's subcommands",
                           (existing.calls + created.calls + plain.calls).allSatisfy {
                               launcherSubcommands.contains(tmuxSubcommand($0.arguments))
                           }, "a subcommand outside the launcher's list was used"))
    return outcomes
}

/// Each refusal throws its typed error and starts no process.
private func refusalOutcomes(socket: String, directory: String) -> [Outcome] {
    let session = "agentic-refused-000001"
    let good = ["AGENTIC_TASK": "t1"]
    var outcomes = [Outcome]()
    func refuse<E: Error & Equatable>(_ label: String, _ expected: E, _ body: (TmuxLauncher) throws -> TaskWindowOutcome) {
        let runner = RecordingRunner()
        outcomes.append(expectError("task window refusal: \(label)", expected) {
            try body(TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: runner))
        })
        outcomes.append(expect("task window refusal: no process for \(label)", runner.calls.isEmpty,
                               "\(runner.calls.count) call(s) were made"))
    }
    for name in ["main", "", "agentic-", "agentic-a:b", "agentic-a;b", "agentic-$HOME", "agentic-A"] {
        refuse("session \(name.debugDescription)", TmuxError.invalidSession(name)) {
            try $0.openTaskWindow(session: name, directory: directory, windowName: "x", environment: good, command: "c")
        }
    }
    for key in ["lower", "1A", "A-B", "A B", "", "A=B", "A\nB", "A\u{0}B"] {
        refuse("environment name \(key.debugDescription)", TaskWindowError.invalidEnvironmentName(key)) {
            try $0.openTaskWindow(session: session, directory: directory, windowName: "x", environment: [key: "v"], command: "c")
        }
    }
    refuse("environment value with a line break", TaskWindowError.unsafeText("AGENTIC_TASK")) {
        try $0.openTaskWindow(session: session, directory: directory, windowName: "x", environment: ["AGENTIC_TASK": "a\nb"], command: "c")
    }
    refuse("environment value with NUL", TaskWindowError.unsafeText("AGENTIC_TASK")) {
        try $0.openTaskWindow(session: session, directory: directory, windowName: "x", environment: ["AGENTIC_TASK": "a\u{0}b"], command: "c")
    }
    refuse("command with a line break", TaskWindowError.unsafeText("command")) {
        try $0.openTaskWindow(session: session, directory: directory, windowName: "x", environment: good, command: "claude\nrm -rf x")
    }
    refuse("command with NUL", TaskWindowError.unsafeText("command")) {
        try $0.openTaskWindow(session: session, directory: directory, windowName: "x", environment: good, command: "claude\u{0}")
    }
    refuse("missing directory", TmuxError.directoryNotFound("/nonexistent/agentic-task-directory")) {
        try $0.openTaskWindow(session: session, directory: "/nonexistent/agentic-task-directory",
                              windowName: "x", environment: good, command: "c")
    }
    let noBinary = "/nonexistent/agentic-tmux"
    let runner = RecordingRunner()
    outcomes.append(expectError("task window refusal: missing tmux binary", TmuxError.tmuxNotExecutable(noBinary)) {
        try TmuxLauncher(tmux: URL(fileURLWithPath: noBinary), socket: socket, runner: runner)
            .openTaskWindow(session: session, directory: directory, windowName: "x", environment: good, command: "c")
    })
    outcomes.append(expect("task window refusal: no process for a missing binary", runner.calls.isEmpty))
    return outcomes
}

/// The window name is one line, at most 30 characters, and `task` when nothing is left. Read from the
/// `-n` argument of the recorded `new-window` call.
private func windowNameOutcomes(socket: String, directory: String) -> [Outcome] {
    let cases: [(String, String)] = [
        ("a short name is kept", "Fix login"),
        ("a long name is cut to 30 characters", String(repeating: "a", count: 40)),
        ("an empty name becomes task", ""),
        ("a blank name becomes task", "   \n\t "),
        ("line breaks become spaces", "line one\nline two"),
        ("NUL and tabs become spaces", "a\u{0}b\tc"),
        ("the cut is trimmed again", "abcdefghijklmnopqrstuvwxyz123 xyz"),
    ]
    let expectedNames = [
        "Fix login",
        String(repeating: "a", count: 30),
        "task",
        "task",
        "line one line two",
        "a b c",
        "abcdefghijklmnopqrstuvwxyz123",
    ]
    var outcomes = [Outcome]()
    for ((label, raw), expected) in zip(cases, expectedNames) {
        let runner = RecordingRunner { arguments in
            tmuxSubcommand(arguments) == "has-session"
                ? ProcessResult(status: 0, stdout: "", stderr: "")
                : ProcessResult(status: 0, stdout: "@9\n", stderr: "")
        }
        _ = try? TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: runner).openTaskWindow(
            session: "agentic-names-000001", directory: directory, windowName: raw, environment: [:], command: "c"
        )
        let window = runner.calls.first { tmuxSubcommand($0.arguments) == "new-window" }?.arguments ?? []
        let name = window.firstIndex(of: "-n").map { window[$0 + 1] } ?? "<none>"
        outcomes.append(expectEqual("task window name: \(label)", name, expected))
    }
    return outcomes
}

/// Typed failures of the window calls: a failing new-window stops the sequence, and output that is
/// not a window id is refused.
private func failureOutcomes(socket: String, session: String, directory: String) -> [Outcome] {
    let failingWindow = RecordingRunner { arguments in
        switch tmuxSubcommand(arguments) {
        case "has-session": return ProcessResult(status: 0, stdout: "", stderr: "")
        case "new-window": return ProcessResult(status: 1, stdout: "", stderr: "no room")
        default: return ProcessResult(status: 0, stdout: "", stderr: "")
        }
    }
    let windowFails = expectError(
        "task window failure: new-window status and stderr are reported",
        TmuxError.commandFailed(step: "new-window", status: 1, stderr: "no room")
    ) {
        try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: failingWindow)
            .openTaskWindow(session: session, directory: directory, windowName: "x", environment: [:], command: "c")
    }
    let nothingTyped = expect("task window failure: nothing is typed after a failed new-window",
                              failingWindow.calls.count == 2, "calls: \(failingWindow.calls.count)")

    let noID = RecordingRunner { arguments in
        tmuxSubcommand(arguments) == "has-session"
            ? ProcessResult(status: 0, stdout: "", stderr: "")
            : ProcessResult(status: 0, stdout: "@x\n", stderr: "")
    }
    let badID = expectError(
        "task window failure: new-window output that is not a window id is refused",
        TmuxError.unexpectedOutput(step: "new-window", stdout: "@x")
    ) {
        try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: noID)
            .openTaskWindow(session: session, directory: directory, windowName: "x", environment: [:], command: "c")
    }

    let noSessionID = RecordingRunner { arguments in
        tmuxSubcommand(arguments) == "has-session" ? ProcessResult(status: 1, stdout: "", stderr: "")
            : ProcessResult(status: 0, stdout: "", stderr: "")
    }
    let badSessionID = expectError(
        "task window failure: new-session output without a window id is refused",
        TmuxError.unexpectedOutput(step: "new-session", stdout: "")
    ) {
        try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: noSessionID)
            .openTaskWindow(session: session, directory: directory, windowName: "x", environment: [:], command: "c")
    }
    return [windowFails, nothingTyped, badID, badSessionID]
}

/// `paneNumbers(window:)`: the exact call, the parsed numbers, refusals of a bad id before any process,
/// and typed failures.
private func paneNumberOutcomes(socket: String) -> [Outcome] {
    let listed = RecordingRunner { _ in ProcessResult(status: 0, stdout: "%36\n%40\n", stderr: "") }
    let numbers = try? TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: listed).paneNumbers(window: "@7")
    var outcomes = [
        expectEqual("task window panes: parsed pane numbers", numbers, [36, 40]),
        expectEqual("task window panes: exact call", listed.calls.map(\.arguments), [
            ["-L", socket, "list-panes", "-t", "@7", "-F", "#{pane_id}"],
        ]),
    ]
    for bad in ["7", "@", "@7 ", "%7", "@7;kill-server", "@7\n", "", "@-1"] {
        let runner = RecordingRunner()
        outcomes.append(expectError("task window panes: window id \(bad.debugDescription) is refused",
                                    TaskWindowError.invalidWindow(bad)) {
            try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: runner).paneNumbers(window: bad)
        })
        outcomes.append(expect("task window panes: no process for \(bad.debugDescription)", runner.calls.isEmpty))
    }
    let failing = RecordingRunner { _ in ProcessResult(status: 1, stdout: "", stderr: "can't find window") }
    outcomes.append(expectError("task window panes: a failed list-panes is reported",
                                TmuxError.commandFailed(step: "list-panes", status: 1, stderr: "can't find window")) {
        try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: failing).paneNumbers(window: "@7")
    })
    return outcomes
}
