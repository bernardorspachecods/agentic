import Foundation
import AgenticCore

/// `TmuxLauncher.displayedPaneNumbers`, the query asked before `open`: against a recording fake
/// runner, its exact calls and answers, that it only reads, and its refusals before any process.
func tmuxDisplayedPanesChecks() throws -> [Outcome] {
    let socket = "agentic-check-sock"
    let session = "agentic-meu-projeto-3f2a9c"

    func runner(hasSession: Int32, clients: String, panes: String) -> RecordingRunner {
        RecordingRunner { arguments in
            switch tmuxSubcommand(arguments) {
            case "has-session": return ProcessResult(status: hasSession, stdout: "", stderr: "")
            case "list-clients": return ProcessResult(status: 0, stdout: clients, stderr: "")
            case "list-panes": return ProcessResult(status: 0, stdout: panes, stderr: "")
            default: return ProcessResult(status: 0, stdout: "", stderr: "")
            }
        }
    }
    func launcher(_ runner: RecordingRunner) -> TmuxLauncher {
        TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: runner)
    }

    var outcomes = [Outcome]()

    let displayed = runner(hasSession: 0, clients: "/dev/ttys001\n", panes: "%36\n%40\n%36\n")
    let numbers = try launcher(displayed).displayedPaneNumbers(session: session)
    outcomes.append(expectEqual("tmux displayed panes: an existing displayed session gives its pane numbers", numbers, [36, 40]))
    outcomes.append(expectEqual("tmux displayed panes: exact call sequence", displayed.calls.map(\.arguments), [
        ["-L", socket, "has-session", "-t", "=\(session)"],
        ["-L", socket, "list-clients", "-t", "=\(session)", "-F", "#{client_name}"],
        ["-L", socket, "list-panes", "-s", "-t", "=\(session)", "-F", "#{pane_id}"],
    ]))

    let absent = runner(hasSession: 1, clients: "", panes: "%1\n")
    outcomes.append(expectEqual("tmux displayed panes: a missing session is nil",
                                try launcher(absent).displayedPaneNumbers(session: session), nil))
    outcomes.append(expectEqual("tmux displayed panes: a missing session stops after has-session",
                                absent.calls.map { tmuxSubcommand($0.arguments) }, ["has-session"]))

    let noClient = runner(hasSession: 0, clients: "\n", panes: "%1\n")
    outcomes.append(expectEqual("tmux displayed panes: a session no client displays is nil (the attach path)",
                                try launcher(noClient).displayedPaneNumbers(session: session), nil))
    outcomes.append(expect("tmux displayed panes: a session no client displays is not asked for panes",
                           !noClient.calls.contains { tmuxSubcommand($0.arguments) == "list-panes" }, "list-panes ran"))

    let noPanes = runner(hasSession: 0, clients: "/dev/ttys001\n", panes: "\n")
    outcomes.append(expectEqual("tmux displayed panes: no panes is nil",
                                try launcher(noPanes).displayedPaneNumbers(session: session), nil))

    let allCalls = displayed.calls + absent.calls + noClient.calls + noPanes.calls
    let subcommands = Set(allCalls.map { tmuxSubcommand($0.arguments) })
    outcomes.append(expect("tmux displayed panes: only has-session, list-clients and list-panes run",
                           subcommands.isSubset(of: ["has-session", "list-clients", "list-panes"]), "ran \(subcommands)"))
    outcomes.append(expect("tmux displayed panes: nothing is typed, created or destroyed",
                           allCalls.flatMap(\.arguments).allSatisfy {
                               !$0.hasPrefix("kill") && !$0.hasPrefix("send") && !$0.hasPrefix("new") && $0 != "attach"
                           }, "a writing call appeared"))
    outcomes.append(expect("tmux displayed panes: every call carries -L <socket> and no TMUX",
                           allCalls.allSatisfy { $0.arguments.prefix(2) == ["-L", socket] && $0.environment["TMUX"] == nil },
                           "a call lacked the socket or carried TMUX"))

    let failing = RecordingRunner { arguments in
        ProcessResult(status: tmuxSubcommand(arguments) == "list-panes" ? 1 : 0, stdout: "x", stderr: "no panes")
    }
    outcomes.append(expectError("tmux displayed panes: a failing list-panes is a typed error",
                                TmuxError.commandFailed(step: "list-panes", status: 1, stderr: "no panes")) {
        try launcher(failing).displayedPaneNumbers(session: session)
    })

    outcomes += hostileOutcomes(socket: socket)
    outcomes += parserOutcomes()
    return outcomes
}

private func hostileOutcomes(socket: String) -> [Outcome] {
    var outcomes = [Outcome]()
    for name in ["-main", "", "agentic-a:b", "agentic-a b", "agentic-$HOME", "agentic-a\nb", "agentic-Upper", "agentic-a;b"] {
        let runner = RecordingRunner()
        let error = expectError("tmux displayed panes: session \(name.debugDescription) is refused",
                                TmuxError.invalidSession(name)) {
            try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: runner).displayedPaneNumbers(session: name)
        }
        outcomes.append(error)
        outcomes.append(expect("tmux displayed panes: no process started for \(name.debugDescription)",
                               runner.calls.isEmpty, "\(runner.calls.count) call(s)"))
    }
    let runner = RecordingRunner()
    let missing = "/nonexistent/agentic-tmux"
    outcomes.append(expectError("tmux displayed panes: a missing tmux binary is refused",
                                TmuxError.tmuxNotExecutable(missing)) {
        try TmuxLauncher(tmux: URL(fileURLWithPath: missing), socket: socket, runner: runner)
            .displayedPaneNumbers(session: "agentic-meu-projeto-3f2a9c")
    })
    outcomes.append(expect("tmux displayed panes: no process started for a missing binary", runner.calls.isEmpty))
    return outcomes
}

private func parserOutcomes() -> [Outcome] {
    [
        expectEqual("tmux pane numbers: normal lines", TmuxLauncher.parsePaneNumbers("%36\n%40\n"), [36, 40]),
        expectEqual("tmux pane numbers: empty text", TmuxLauncher.parsePaneNumbers(""), []),
        expectEqual("tmux pane numbers: spaces, CRLF and repeats are tolerated",
                    TmuxLauncher.parsePaneNumbers(" %7 \r\n%7\r\n%12\n"), [7, 12]),
        expectEqual("tmux pane numbers: anything that is not %digits is ignored",
                    TmuxLauncher.parsePaneNumbers("36\n%\n%x\n%-1\n%3 4\n@5\n%99999999999999999999\n%8\n"), [8]),
        expectEqual("tmux pane numbers: hostile text is ignored",
                    TmuxLauncher.parsePaneNumbers("%1\"; do shell script \"rm\"; %2"), []),
    ]
}
