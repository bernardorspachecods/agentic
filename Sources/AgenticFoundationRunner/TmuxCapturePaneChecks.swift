import Foundation
import AgenticCore

/// `TmuxLauncher.capturePane(window:session:)` against a recording runner: the exact read-only calls with and without
/// a session name, the built preview, refusals before any process starts, and the typed failure of either call.
func tmuxCapturePaneChecks() -> [Outcome] {
    let socket = "agentic-check-sock"
    let answers: @Sendable ([String]) -> ProcessResult = { arguments in
        let step = tmuxSubcommand(arguments)
        return step == "display-message"
            ? ProcessResult(status: 0, stdout: "80\n", stderr: "")
            : ProcessResult(status: 0, stdout: "one  \ntwo\n\n", stderr: "")
    }
    let named = RecordingRunner(respond: answers)
    let namedPreview = try? TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: named)
        .capturePane(window: "@7", session: "work")
    let bare = RecordingRunner(respond: answers)
    _ = try? TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: bare).capturePane(window: "@7", session: nil)
    var outcomes = [
        expectEqual("tmux capture pane: preview lines", namedPreview?.lines, ["one", "two"]),
        expectEqual("tmux capture pane: preview width", namedPreview?.width, 80),
        expectEqual("tmux capture pane: exact calls with a session", named.calls.map(\.arguments), [
            ["-L", socket, "display-message", "-p", "-t", "work:@7", "#{pane_width}"],
            ["-L", socket, "capture-pane", "-p", "-t", "work:@7"],
        ]),
        expectEqual("tmux capture pane: exact calls without a session", bare.calls.map(\.arguments), [
            ["-L", socket, "display-message", "-p", "-t", "@7", "#{pane_width}"],
            ["-L", socket, "capture-pane", "-p", "-t", "@7"],
        ]),
    ]
    for bad in ["7", "@", "@7 ", "@7;kill-server", ""] {
        let runner = RecordingRunner()
        outcomes.append(expectError("tmux capture pane: window id \(bad.debugDescription) is refused",
                                    TaskWindowError.invalidWindow(bad)) {
            try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: runner).capturePane(window: bad, session: nil)
        })
        outcomes.append(expect("tmux capture pane: no process for \(bad.debugDescription)", runner.calls.isEmpty))
    }
    let failingWidth = RecordingRunner { _ in ProcessResult(status: 1, stdout: "", stderr: "no window") }
    outcomes.append(expectError("tmux capture pane: a failed display-message is reported",
                                TmuxError.commandFailed(step: "display-message", status: 1, stderr: "no window")) {
        try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: failingWidth).capturePane(window: "@7", session: "work")
    })
    let failingCapture = RecordingRunner { arguments in
        tmuxSubcommand(arguments) == "capture-pane"
            ? ProcessResult(status: 1, stdout: "", stderr: "gone")
            : ProcessResult(status: 0, stdout: "80\n", stderr: "")
    }
    outcomes.append(expectError("tmux capture pane: a failed capture-pane is reported",
                                TmuxError.commandFailed(step: "capture-pane", status: 1, stderr: "gone")) {
        try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: failingCapture).capturePane(window: "@7", session: "work")
    })
    return outcomes
}
