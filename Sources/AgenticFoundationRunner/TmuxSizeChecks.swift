import Foundation
import AgenticCore

/// The launcher's size option against a recording runner: `-x`/`-y` only on session creation, in
/// the argument array, never on a window or any other call. No tmux server is contacted.
func tmuxSizeChecks() throws -> [Outcome] {
    try withSandbox { base in
        let socket = "agentic-check-sock"
        let session = "agentic-size-000005"
        let directory = base.appendingPathComponent("Sized Project", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let dir = directory.path
        let size = TerminalSize.clamped(columns: 100, rows: 30)

        let createRunner = RecordingRunner { arguments in
            tmuxSubcommand(arguments) == "has-session"
                ? ProcessResult(status: 1, stdout: "", stderr: "can't find session")
                : ProcessResult(status: 0, stdout: "", stderr: "")
        }
        let created = try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, command: "echo agentic-launched",
                                       size: size, runner: createRunner)
            .open(session: session, directory: dir)
        var outcomes = [
            expectEqual("tmux size: a sized create is createdSession", created.kind, .createdSession),
            expectEqual("tmux size: a sized create passes -x and -y to new-session", createRunner.calls.map(\.arguments), [
                ["-L", socket, "has-session", "-t", "=\(session)"],
                ["-L", socket, "new-session", "-d", "-s", session, "-c", dir, "-x", "100", "-y", "30"],
                ["-L", socket, "send-keys", "-t", "=\(session):", "-l", "echo agentic-launched"],
                ["-L", socket, "send-keys", "-t", "=\(session):", "Enter"],
                ["-L", socket, "list-clients", "-t", "=\(session)", "-F", "#{client_name}"],
            ]),
        ]

        let addRunner = RecordingRunner { arguments in
            switch tmuxSubcommand(arguments) {
            case "new-window": return ProcessResult(status: 0, stdout: "@8\n", stderr: "")
            case "list-clients": return ProcessResult(status: 0, stdout: "/dev/ttys002\n", stderr: "")
            default: return ProcessResult(status: 0, stdout: "", stderr: "")
            }
        }
        let added = try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, command: "echo agentic-launched",
                                     size: size, runner: addRunner)
            .open(session: session, directory: dir)
        outcomes.append(expectEqual("tmux size: a sized add is addedWindow", added.kind, .addedWindow))
        outcomes.append(expectEqual("tmux size: adding a window passes no size", addRunner.calls.map(\.arguments), [
            ["-L", socket, "has-session", "-t", "=\(session)"],
            ["-L", socket, "new-window", "-t", "=\(session):", "-c", dir, "-P", "-F", "#{window_id}"],
            ["-L", socket, "send-keys", "-t", "@8", "-l", "echo agentic-launched"],
            ["-L", socket, "send-keys", "-t", "@8", "Enter"],
            ["-L", socket, "list-clients", "-t", "=\(session)", "-F", "#{client_name}"],
        ]))

        let plainRunner = RecordingRunner { arguments in
            tmuxSubcommand(arguments) == "has-session"
                ? ProcessResult(status: 1, stdout: "", stderr: "can't find session")
                : ProcessResult(status: 0, stdout: "", stderr: "")
        }
        _ = try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, command: "echo agentic-launched", runner: plainRunner)
            .open(session: session, directory: dir)
        outcomes.append(expect("tmux size: no size option means new-session has no -x or -y",
                               plainRunner.calls.contains { tmuxSubcommand($0.arguments) == "new-session"
                                   && !$0.arguments.contains("-x") && !$0.arguments.contains("-y") }
                                   && plainRunner.calls.allSatisfy { !$0.arguments.contains("-x") && !$0.arguments.contains("-y") },
                               "a -x or -y appeared without a size"))

        let allCalls = createRunner.calls + addRunner.calls + plainRunner.calls
        outcomes.append(expect("tmux size: only the five launcher subcommands are used",
                               allCalls.allSatisfy { launcherSubcommands.contains(tmuxSubcommand($0.arguments)) },
                               "a subcommand outside the launcher's set was used"))
        outcomes.append(expect("tmux size: -x and -y appear only on new-session",
                               allCalls.allSatisfy { call in
                                   let sizeFlags = call.arguments.contains("-x") || call.arguments.contains("-y")
                                   return !sizeFlags || tmuxSubcommand(call.arguments) == "new-session"
                               },
                               "a size flag appeared on a call other than new-session"))
        return outcomes
    }
}
