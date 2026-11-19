import Foundation
import AgenticCore

/// `TmuxLauncher` against a recording runner: the exact calls, their order, and every refusal
/// before a process starts. No tmux server is contacted.
func tmuxLauncherChecks() throws -> [Outcome] {
    try withSandbox { base in
        let socket = "agentic-check-sock"
        let session = "agentic-meu-projeto-3f2a9c"
        let directory = base.appendingPathComponent("Meu Projeto; 'quoted' dir", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let dir = directory.path
        var outcomes = [Outcome]()

        // Create path: has-session says absent, so new-session, then the command typed into the session.
        let createRunner = RecordingRunner { arguments in
            tmuxSubcommand(arguments) == "has-session"
                ? ProcessResult(status: 1, stdout: "", stderr: "can't find session")
                : ProcessResult(status: 0, stdout: "", stderr: "")
        }
        let createLauncher = TmuxLauncher(tmux: fakeTmuxURL, socket: socket, command: "echo agentic-launched", runner: createRunner)
        let created = try createLauncher.open(session: session, directory: dir)
        outcomes.append(expectEqual("tmux create: outcome is createdSession", created.kind, .createdSession))
        outcomes.append(expectEqual("tmux create: no client means needsAttach", created.needsAttach, true))
        outcomes.append(expectEqual("tmux create: exact call sequence", createRunner.calls.map(\.arguments), [
            ["-L", socket, "has-session", "-t", "=\(session)"],
            ["-L", socket, "new-session", "-d", "-s", session, "-c", dir],
            ["-L", socket, "send-keys", "-t", "=\(session):", "-l", "echo agentic-launched"],
            ["-L", socket, "send-keys", "-t", "=\(session):", "Enter"],
            ["-L", socket, "list-clients", "-t", "=\(session)", "-F", "#{client_name}"],
        ]))

        // Add path: has-session says present, so new-window prints the id the keys go to.
        let addRunner = RecordingRunner { arguments in
            switch tmuxSubcommand(arguments) {
            case "new-window": return ProcessResult(status: 0, stdout: "@7\n", stderr: "")
            case "list-clients": return ProcessResult(status: 0, stdout: "/dev/ttys001\n", stderr: "")
            default: return ProcessResult(status: 0, stdout: "", stderr: "")
            }
        }
        let addLauncher = TmuxLauncher(tmux: fakeTmuxURL, socket: socket, command: "echo agentic-launched", runner: addRunner)
        let added = try addLauncher.open(session: session, directory: dir)
        outcomes.append(expectEqual("tmux add: outcome is addedWindow", added.kind, .addedWindow))
        outcomes.append(expectEqual("tmux add: a client means no attach needed", added.needsAttach, false))
        outcomes.append(expectEqual("tmux add: exact call sequence, keys go to the new window id", addRunner.calls.map(\.arguments), [
            ["-L", socket, "has-session", "-t", "=\(session)"],
            ["-L", socket, "new-window", "-t", "=\(session):", "-c", dir, "-P", "-F", "#{window_id}"],
            ["-L", socket, "send-keys", "-t", "@7", "-l", "echo agentic-launched"],
            ["-L", socket, "send-keys", "-t", "@7", "Enter"],
            ["-L", socket, "list-clients", "-t", "=\(session)", "-F", "#{client_name}"],
        ]))

        let allCalls = createRunner.calls + addRunner.calls
        outcomes += callSafetyOutcomes(allCalls, socket: socket)
        outcomes += childEnvironmentOutcomes(allCalls)
        outcomes += failureOutcomes(socket: socket, session: session, directory: dir)
        outcomes += refusalOutcomes(socket: socket, directory: dir, base: base)
        return outcomes
    }
}

/// Every recorded call: the five subcommands only, always on the socket, never `-D`, `kill-*`
/// or attach.
private func callSafetyOutcomes(_ calls: [RecordingRunner.Call], socket: String) -> [Outcome] {
    let subcommands = calls.map { tmuxSubcommand($0.arguments) }
    let allAllowed = subcommands.allSatisfy { launcherSubcommands.contains($0) }
    let allOnSocket = calls.allSatisfy { $0.arguments.prefix(2) == ["-L", socket] }
    let flags = calls.flatMap(\.arguments)
    return [
        expect("tmux calls: only the five named subcommands",
               allAllowed && !subcommands.isEmpty, "subcommands were \(subcommands)"),
        expect("tmux calls: every call carries -L <socket>", allOnSocket, "a call lacked -L"),
        expect("tmux calls: no -D, kill-*, attach or detach",
               !flags.contains("-D") && !flags.contains("detach-client")
                   && !flags.contains { $0.hasPrefix("kill") || $0 == "attach" || $0 == "attach-session" },
               "a forbidden flag or subcommand appeared"),
    ]
}

/// The child environment never carries TMUX, both in the helper and in the calls recorded.
private func childEnvironmentOutcomes(_ calls: [RecordingRunner.Call]) -> [Outcome] {
    let stripped = TmuxLauncher.childEnvironment(from: ["TMUX": "/private/tmp/tmux-501/default,1,0", "PATH": "/bin"])
    return [
        expect("tmux environment: TMUX is removed from the child environment",
               stripped["TMUX"] == nil && stripped["PATH"] == "/bin", "got \(stripped)"),
        expect("tmux environment: recorded calls never carry TMUX",
               calls.allSatisfy { $0.environment["TMUX"] == nil }, "a call carried TMUX"),
    ]
}

/// Failures of a tmux call are typed, carry the step and stderr, and stop the sequence.
private func failureOutcomes(socket: String, session: String, directory: String) -> [Outcome] {
    let failingNewSession = RecordingRunner { arguments in
        switch tmuxSubcommand(arguments) {
        case "has-session": return ProcessResult(status: 1, stdout: "", stderr: "")
        case "new-session": return ProcessResult(status: 1, stdout: "", stderr: "server exploded")
        default: return ProcessResult(status: 0, stdout: "", stderr: "")
        }
    }
    let newSessionFails = expectError(
        "tmux failure: new-session status and stderr are reported",
        TmuxError.commandFailed(step: "new-session", status: 1, stderr: "server exploded")
    ) {
        try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: failingNewSession)
            .open(session: session, directory: directory)
    }
    let sequenceStopped = failingNewSession.calls.count == 2

    let badStatus = RecordingRunner { arguments in
        ProcessResult(status: tmuxSubcommand(arguments) == "has-session" ? 2 : 0, stdout: "", stderr: "bad has")
    }
    let hasSessionFails = expectError(
        "tmux failure: has-session with another status is an error, not absent",
        TmuxError.commandFailed(step: "has-session", status: 2, stderr: "bad has")
    ) {
        try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: badStatus).open(session: session, directory: directory)
    }

    let noID = RecordingRunner { arguments in
        tmuxSubcommand(arguments) == "has-session" ? ProcessResult(status: 0, stdout: "", stderr: "")
            : ProcessResult(status: 0, stdout: "not-an-id\n", stderr: "")
    }
    let noWindowID = expectError(
        "tmux failure: new-window output without a window id is refused",
        TmuxError.unexpectedOutput(step: "new-window", stdout: "not-an-id")
    ) {
        try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: noID).open(session: session, directory: directory)
    }
    return [
        newSessionFails,
        expect("tmux failure: nothing is typed after a failed new-session", sequenceStopped,
               "calls after the failure: \(failingNewSession.calls.count)"),
        hasSessionFails,
        noWindowID,
    ]
}

/// Refused input (hostile names, missing directories, a missing binary) throws its typed error
/// and starts no process.
private func refusalOutcomes(socket: String, directory: String, base: URL) -> [Outcome] {
    let hostile = [
        "main", "", "agentic-", "agentic", "agentic-a:b", "agentic-a.b", "agentic-a b", "agentic-a;b",
        "agentic-$HOME", "agentic-a'b", "agentic-a\"b", "agentic-a\nb", "x-agentic-a", "agentic-Upper",
        "agentic-a/b", "agentic-a=b", "agentic-a\\b",
    ]
    var outcomes = [Outcome]()
    for name in hostile {
        outcomes += refusal("session \(name.debugDescription)", TmuxError.invalidSession(name)) { runner in
            try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: runner)
                .open(session: name, directory: directory)
        }
    }

    let session = "agentic-refused-000001"
    let missing = base.appendingPathComponent("does-not-exist").path
    let plainFile = base.appendingPathComponent("plain.txt")
    try? write(plainFile, "x")
    outcomes += refusal("missing directory", TmuxError.directoryNotFound(missing)) { runner in
        try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: runner).open(session: session, directory: missing)
    }
    outcomes += refusal("file as directory", TmuxError.directoryNotFound(plainFile.path)) { runner in
        try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: runner)
            .open(session: session, directory: plainFile.path)
    }
    let missingBinary = "/nonexistent/agentic-tmux"
    outcomes += refusal("missing tmux binary", TmuxError.tmuxNotExecutable(missingBinary)) { runner in
        try TmuxLauncher(tmux: URL(fileURLWithPath: missingBinary), socket: socket, runner: runner)
            .open(session: session, directory: directory)
    }
    return outcomes
}

/// Two outcomes for one refusal: the typed error, and that no process was started.
private func refusal(
    _ label: String,
    _ expected: TmuxError,
    _ body: (RecordingRunner) throws -> TmuxLauncher.Outcome
) -> [Outcome] {
    let runner = RecordingRunner()
    let error = expectError("tmux refusal: \(label) is refused", expected) { try body(runner) }
    let noProcess = expect("tmux refusal: no process started for \(label)", runner.calls.isEmpty,
                           "\(runner.calls.count) call(s) were made")
    return [error, noProcess]
}
