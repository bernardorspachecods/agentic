import Foundation
import AgenticCore

/// `TmuxLauncher.paneNumbers(window:)` against a recording runner: the exact call, the parsed numbers,
/// refusals of a bad window id before any process starts, and the typed failure. No tmux server is contacted.
func tmuxWindowPanesChecks() -> [Outcome] {
    let socket = "agentic-check-sock"
    let listed = RecordingRunner { _ in ProcessResult(status: 0, stdout: "%36\n%40\n", stderr: "") }
    let numbers = try? TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: listed).paneNumbers(window: "@7")
    var outcomes = [
        expectEqual("tmux window panes: parsed pane numbers", numbers, [36, 40]),
        expectEqual("tmux window panes: exact call", listed.calls.map(\.arguments), [
            ["-L", socket, "list-panes", "-t", "@7", "-F", "#{pane_id}"],
        ]),
    ]
    for bad in ["7", "@", "@7 ", "%7", "@7;kill-server", "@7\n", "", "@-1"] {
        let runner = RecordingRunner()
        outcomes.append(expectError("tmux window panes: window id \(bad.debugDescription) is refused",
                                    TaskWindowError.invalidWindow(bad)) {
            try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: runner).paneNumbers(window: bad)
        })
        outcomes.append(expect("tmux window panes: no process for \(bad.debugDescription)", runner.calls.isEmpty))
    }
    let failing = RecordingRunner { _ in ProcessResult(status: 1, stdout: "", stderr: "can't find window") }
    outcomes.append(expectError("tmux window panes: a failed list-panes is reported",
                                TmuxError.commandFailed(step: "list-panes", status: 1, stderr: "can't find window")) {
        try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: failing).paneNumbers(window: "@7")
    })
    return outcomes
}
