import Foundation
import AgenticCore

/// A `session` object of a task as `bkf` prints it, with the window and, when given, the session name.
private func windowSession(_ window: String?, tmuxSession: String? = nil) -> String {
    let windowText = window.map { "\"\($0)\"" } ?? "null"
    let sessionText = tmuxSession.map { ", \"tmux_session\": \"\($0)\"" } ?? ""
    return #"{"tmux_window": \#(windowText)\#(sessionText)}"#
}

/// `TmuxLauncher.liveWindows()` and `parseWindows` on a recording runner, and the rule `BoardLiveTasks` applies:
/// a Working, Needs you or To be merged card stays only while its tmux window exists, a to-do and a failed task are
/// always listed, a reused window id in another session does not count, and Keep Awake counts only the working
/// tasks that pass the same rule.
func tmuxLiveWindowChecks() -> [Outcome] {
    tmuxWindowListingChecks() + boardLiveTaskChecks()
}

private func tmuxWindowListingChecks() -> [Outcome] {
    let socket = "agentic-check-sock"
    let listing = RecordingRunner { _ in
        ProcessResult(status: 0, stdout: "@3 agentic-a\n@12 agentic-b\n", stderr: "")
    }
    let windows = try? TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: listing).liveWindows()
    let noServer = RecordingRunner { _ in
        ProcessResult(status: 1, stdout: "", stderr: "no server running on /tmp/tmux-501/default\n")
    }
    let noSocket = RecordingRunner { _ in
        ProcessResult(status: 1, stdout: "", stderr: "error connecting to /tmp/tmux-501/default (No such file or directory)\n")
    }
    let failing = RecordingRunner { _ in ProcessResult(status: 1, stdout: "", stderr: "unexpected") }
    return [
        expectEqual("tmux windows: parsed windows keep their id and session name",
                    windows, [LiveTmuxWindow(id: "@3", session: "agentic-a"), LiveTmuxWindow(id: "@12", session: "agentic-b")]),
        expectEqual("tmux windows: exact call lists every window of every session, read only",
                    listing.calls.map(\.arguments),
                    [["-L", socket, "list-windows", "-a", "-F", "#{window_id} #{session_name}"]]),
        expectEqual("tmux windows: no server means no windows, not an error",
                    try? TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: noServer).liveWindows(), []),
        expectEqual("tmux windows: an unreachable socket means no windows, not an error",
                    try? TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: noSocket).liveWindows(), []),
        expectError("tmux windows: any other failure is reported",
                    TmuxError.commandFailed(step: "list-windows", status: 1, stderr: "unexpected")) {
            try TmuxLauncher(tmux: fakeTmuxURL, socket: socket, runner: failing).liveWindows()
        },
        expectEqual("tmux windows: a line with no window id is ignored",
                    TmuxLauncher.parseWindows("garbage\n%4 agentic-x\n@5\n\n@6 agentic-y\n"),
                    [LiveTmuxWindow(id: "@6", session: "agentic-y")]),
        expectEqual("tmux windows: a session name with a space is kept whole",
                    TmuxLauncher.parseWindows("@7 my session\n"), [LiveTmuxWindow(id: "@7", session: "my session")]),
        expectEqual("tmux windows: empty output lists nothing", TmuxLauncher.parseWindows(""), []),
    ]
}

private func boardLiveTaskChecks() -> [Outcome] {
    let windows = [LiveTmuxWindow(id: "@3", session: "agentic-a"), LiveTmuxWindow(id: "@5", session: "agentic-b")]
    let tasks = [
        boardTask("todo", status: "todo", session: windowSession(nil)),
        boardTask("working-live", status: "working", session: windowSession("@3", tmuxSession: "agentic-a")),
        boardTask("working-gone", status: "working", session: windowSession("@4", tmuxSession: "agentic-a")),
        boardTask("failed-gone", status: "failed", session: windowSession("@8", tmuxSession: "agentic-a")),
        boardTask("failed-with-window", status: "failed", session: windowSession("@3", tmuxSession: "agentic-a")),
        boardTask("merge-live", status: "to-merge", session: windowSession("@5", tmuxSession: "agentic-b")),
        boardTask("merge-no-window", status: "to-merge", session: windowSession(nil)),
        boardTask("reused-id", status: "working", session: windowSession("@3", tmuxSession: "agentic-old")),
        boardTask("no-session-name", status: "review", session: windowSession("@5")),
        boardTask("no-session-object", status: "failed", session: "null"),
    ]
    let listed = BoardLiveTasks.listed(tasks, windows: windows).map(\.id)
    let noWindows = BoardLiveTasks.listed(tasks, windows: []).map(\.id)
    return [
        expectEqual("board live tasks: a to-do and a failed task are listed whether or not any window exists",
                    noWindows, ["todo", "failed-gone", "failed-with-window", "no-session-object"]),
        expectEqual("board live tasks: a checked task is listed only while its window exists, in listing order",
                    listed, ["todo", "working-live", "failed-gone", "failed-with-window", "merge-live",
                             "no-session-object"]),
        expect("board live tasks: a failed task keeps its card with a closed or missing window",
               listed.contains("failed-gone") && listed.contains("no-session-object")),
        expect("board live tasks: a closed window is no card in Working or To be merged",
               !listed.contains("working-gone")),
        expect("board live tasks: a checked task without a recorded window is no card",
               !listed.contains("merge-no-window")),
        expect("board live tasks: a window id reused by another session does not match",
               !listed.contains("reused-id")),
        expectEqual("board live tasks: a window matches by id alone when the task records no session name",
                    BoardLiveTasks.listed(tasks.filter { $0.id == "no-session-name" },
                                          windows: [LiveTmuxWindow(id: "@5", session: "anything")]).map(\.id),
                    ["no-session-name"]),
        expectEqual("board live tasks: a window read is needed when a non-to-do task records a window",
                    BoardLiveTasks.needsWindowCheck(tasks), true),
        expectEqual("board live tasks: a to-do with a window alone needs no window read",
                    BoardLiveTasks.needsWindowCheck([tasks[0]]), false),
        expectEqual("board live tasks: a working task without a window needs no window read",
                    BoardLiveTasks.needsWindowCheck([boardTask("w", status: "working", session: windowSession(nil))]), false),
        expectEqual("board live tasks: a failed task with a window needs no window read",
                    BoardLiveTasks.needsWindowCheck([boardTask("f", status: "failed", session: windowSession("@3"))]), false),
        expectEqual("board live tasks: no tasks need no window read", BoardLiveTasks.needsWindowCheck([]), false),
    ] + sharedWindowReadChecks() + keepAwakeWindowChecks()
}

/// `BoardLiveTasks.currentWindows`: the one read the board and Keep Awake share. It runs tmux only when a checked
/// task records a window, and without a tmux binary it reads nothing and answers no windows.
private func sharedWindowReadChecks() -> [Outcome] {
    let workingWindow = boardTask("w", status: "working", session: windowSession("@3", tmuxSession: "agentic-a"))
    let idle = RecordingRunner { _ in ProcessResult(status: 0, stdout: "@3 agentic-a\n", stderr: "") }
    let unread = RecordingRunner()
    let read = try? BoardLiveTasks.currentWindows(for: [workingWindow], tmux: fakeTmuxURL, runner: idle)
    let skipped = try? BoardLiveTasks.currentWindows(
        for: [boardTask("t", status: "todo"), boardTask("f", status: "failed", session: windowSession("@3"))],
        tmux: fakeTmuxURL, runner: unread)
    let noTmux = try? BoardLiveTasks.currentWindows(for: [workingWindow], tmux: nil, runner: unread)
    return [
        expectEqual("shared window read: one list-windows when a checked task records a window",
                    read, [LiveTmuxWindow(id: "@3", session: "agentic-a")]),
        expectEqual("shared window read: the call is list-windows -a", idle.calls.map { tmuxSubcommand($0.arguments) }, ["list-windows"]),
        expectEqual("shared window read: no read when no checked task records a window", skipped, []),
        expectEqual("shared window read: no tmux binary means no windows and no process", noTmux, []),
        expect("shared window read: nothing ran when no read was needed", unread.calls.isEmpty),
    ]
}

/// Keep Awake counts the working tasks that pass the window rule: a working task with its window open counts,
/// one whose window is closed does not, and a working task with no recorded window does not.
private func keepAwakeWindowChecks() -> [Outcome] {
    let open = boardTask("open", status: "working", session: windowSession("@3", tmuxSession: "agentic-a"))
    let closed = boardTask("closed", status: "working", session: windowSession("@4", tmuxSession: "agentic-a"))
    let none = boardTask("none", status: "working", session: windowSession(nil))
    let windows = [LiveTmuxWindow(id: "@3", session: "agentic-a")]
    return [
        expectEqual("keep awake window rule: only the working task with an open window counts",
                    KeepAwake.workingCount(BoardLiveTasks.listed([open, closed, none], windows: windows)), 1),
        expectEqual("keep awake window rule: no open window means no working task counts",
                    KeepAwake.workingCount(BoardLiveTasks.listed([open, closed, none], windows: [])), 0),
    ]
}
