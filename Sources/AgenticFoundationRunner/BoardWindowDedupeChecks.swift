import Foundation
import AgenticCore

/// A session object of a task as `bkf` prints it, with the window and, when given, the session name.
private func sessionOf(_ window: String, _ tmuxSession: String? = nil) -> String {
    let sessionText = tmuxSession.map { ", \"tmux_session\": \"\($0)\"" } ?? ""
    return #"{"tmux_window": "\#(window)"\#(sessionText)}"#
}

/// The ids of the tasks `BoardLiveTasks.listed` keeps, in listing order.
private func kept(_ tasks: [BkfTask], _ windows: [LiveTmuxWindow]) -> [String] {
    BoardLiveTasks.listed(tasks, windows: windows).map(\.id)
}

/// One card per live window (`BoardLiveTasks.listed`, step 2): the real shape of several cards on one window, the
/// newest card winning, ties by id, to-merge and merge-failed cards never hidden, failed and unit cards exempt,
/// to-do cards untouched, and a window id reused in another session not hiding the live card.
func boardWindowDedupeChecks() -> [Outcome] {
    // Three live windows, seven cards: @94 has a handoff and three session cards, @96 a handoff and a session card.
    let shape = [
        boardTask("h-94", status: "working", updated: "2026-11-20T10:00:00Z", kind: "handoff", session: sessionOf("@94", "agentic-a")),
        boardTask("s-94-a", status: "working", updated: "2026-11-20T10:05:00Z", session: sessionOf("@94", "agentic-a")),
        boardTask("s-94-b", status: "working", updated: "2026-11-20T10:10:00Z", session: sessionOf("@94", "agentic-a")),
        boardTask("s-94-c", status: "working", updated: "2026-11-20T10:02:00Z", session: sessionOf("@94", "agentic-a")),
        boardTask("h-96", status: "working", updated: "2026-11-20T09:00:00Z", kind: "handoff", session: sessionOf("@96", "agentic-a")),
        boardTask("s-96", status: "working", updated: "2026-11-20T09:30:00Z", session: sessionOf("@96", "agentic-a")),
        boardTask("s-99", status: "working", updated: "2026-11-20T11:00:00Z", session: sessionOf("@99", "agentic-b")),
    ]
    let windows = [
        LiveTmuxWindow(id: "@94", session: "agentic-a"),
        LiveTmuxWindow(id: "@96", session: "agentic-a"),
        LiveTmuxWindow(id: "@99", session: "agentic-b"),
    ]
    return [
        expectEqual("one card per window: seven cards on three windows show three, the newest of each window",
                    kept(shape, windows), ["s-94-b", "s-96", "s-99"]),
        expectEqual("one card per window: Keep Awake counts the same three working cards",
                    KeepAwake.workingCount(BoardLiveTasks.listed(shape, windows: windows)), 3),
        expectEqual("one card per window: a handoff loses to the newer session cards on its window",
                    kept(shape.filter { $0.id.hasPrefix("h-94") || $0.id.hasPrefix("s-94") }, windows), ["s-94-b"]),
        expectEqual("one card per window: ties on the same time go to the smaller id",
                    kept([
                        boardTask("t-b", status: "working", updated: "2026-11-20T10:00:00Z", session: sessionOf("@50", "agentic-a")),
                        boardTask("t-a", status: "working", updated: "2026-11-20T10:00:00Z", session: sessionOf("@50", "agentic-a")),
                    ], [LiveTmuxWindow(id: "@50", session: "agentic-a")]), ["t-a"]),
        expectEqual("one card per window: an unreadable update time loses to a readable one",
                    kept([
                        boardTask("bad", status: "working", updated: "unparseable", session: sessionOf("@70", "agentic-a")),
                        boardTask("good", status: "working", updated: "2026-11-20T10:00:00Z", session: sessionOf("@70", "agentic-a")),
                    ], [LiveTmuxWindow(id: "@70", session: "agentic-a")]), ["good"]),
        expectEqual("one card per window: a card that records no session name competes by window id",
                    kept([
                        boardTask("no-name", status: "working", updated: "2026-11-20T10:00:00Z", session: sessionOf("@71")),
                        boardTask("named", status: "working", updated: "2026-11-20T11:00:00Z", session: sessionOf("@71", "agentic-a")),
                    ], [LiveTmuxWindow(id: "@71", session: "agentic-a")]), ["named"]),
        expectEqual("one card per window: a to-merge card hides a newer working card on its window",
                    kept([
                        boardTask("work-60", status: "working", updated: "2026-11-20T12:00:00Z", session: sessionOf("@60", "agentic-a")),
                        boardTask("merge-60", status: "to-merge", updated: "2026-11-20T08:00:00Z", session: sessionOf("@60", "agentic-a")),
                    ], [LiveTmuxWindow(id: "@60", session: "agentic-a")]), ["merge-60"]),
        expectEqual("one card per window: every to-merge card on a window stays",
                    kept([
                        boardTask("m1", status: "to-merge", updated: "2026-11-20T08:00:00Z", session: sessionOf("@61", "agentic-a")),
                        boardTask("m2", status: "to-merge", updated: "2026-11-20T07:00:00Z", session: sessionOf("@61", "agentic-a")),
                        boardTask("work-61", status: "working", updated: "2026-11-20T12:00:00Z", session: sessionOf("@61", "agentic-a")),
                    ], [LiveTmuxWindow(id: "@61", session: "agentic-a")]), ["m1", "m2"]),
        expectEqual("one card per window: a card whose merge failed stays and hides a newer working card",
                    kept([
                        boardTask("work-62", status: "working", updated: "2026-11-20T12:00:00Z", session: sessionOf("@62", "agentic-a")),
                        boardTask("failed-merge-62", status: "to-merge", updated: "2026-11-20T08:00:00Z",
                                  attention: boardMergeFailed, session: sessionOf("@62", "agentic-a")),
                    ], [LiveTmuxWindow(id: "@62", session: "agentic-a")]), ["failed-merge-62"]),
        expectEqual("one card per window: a failed task is exempt and stays beside the window's card",
                    kept([
                        boardTask("fail-94", status: "failed", updated: "2026-11-20T13:00:00Z", session: sessionOf("@94", "agentic-a")),
                        boardTask("s-94-b", status: "working", updated: "2026-11-20T10:10:00Z", session: sessionOf("@94", "agentic-a")),
                    ], [LiveTmuxWindow(id: "@94", session: "agentic-a")]), ["fail-94", "s-94-b"]),
        expectEqual("one card per window: a unit card is exempt and stays beside the window's card",
                    kept([
                        boardTask("u-94", status: "working", updated: "2026-11-20T14:00:00Z", kind: "unit",
                                  session: sessionOf("@94", "agentic-a")),
                        boardTask("s-94-b", status: "working", updated: "2026-11-20T10:10:00Z", session: sessionOf("@94", "agentic-a")),
                    ], [LiveTmuxWindow(id: "@94", session: "agentic-a")]), ["u-94", "s-94-b"]),
        expectEqual("one card per window: a to-do is untouched by the rule",
                    kept([
                        boardTask("todo", status: "todo"),
                        boardTask("w-old", status: "working", updated: "2026-11-20T09:00:00Z", session: sessionOf("@95", "agentic-a")),
                        boardTask("w-new", status: "working", updated: "2026-11-20T10:00:00Z", session: sessionOf("@95", "agentic-a")),
                    ], [LiveTmuxWindow(id: "@95", session: "agentic-a")]), ["todo", "w-new"]),
        expectEqual("one card per window: cards on different windows never compete",
                    kept([
                        boardTask("on-1", status: "working", updated: "2026-11-20T12:00:00Z", session: sessionOf("@1", "agentic-a")),
                        boardTask("on-2", status: "working", updated: "2026-11-20T08:00:00Z", session: sessionOf("@2", "agentic-a")),
                    ], [LiveTmuxWindow(id: "@1", session: "agentic-a"), LiveTmuxWindow(id: "@2", session: "agentic-a")]),
                    ["on-1", "on-2"]),
        expectEqual("one card per window: a reused window id in another session does not hide the live card",
                    kept([
                        boardTask("reused", status: "working", updated: "2026-11-20T12:00:00Z", session: sessionOf("@90", "agentic-old")),
                        boardTask("live", status: "working", updated: "2026-11-20T08:00:00Z", session: sessionOf("@90", "agentic-a")),
                    ], [LiveTmuxWindow(id: "@90", session: "agentic-a")]), ["live"]),
        expectEqual("one card per window: Claude preference cannot replace a newer non-working winner",
                    BoardLiveTasks.listed([
                        boardTask("review-new", status: "review", updated: "2026-11-20T12:00:00Z", session: sessionOf("@80", "agentic-a")),
                        boardTask("work-live", status: "working", updated: "2026-11-20T08:00:00Z", session: sessionOf("@80", "agentic-a")),
                    ], windows: [LiveTmuxWindow(id: "@80", session: "agentic-a")], preferredClaudeTasks: ["work-live"]).map(\.id),
                    ["review-new"]),
        expectEqual("one card per window: Claude preference preserves the shared working count",
                    KeepAwake.workingCount(BoardLiveTasks.listed([
                        boardTask("work-old", status: "working", updated: "2026-11-20T08:00:00Z", session: sessionOf("@81", "agentic-a")),
                        boardTask("work-live", status: "working", updated: "2026-11-20T12:00:00Z", session: sessionOf("@81", "agentic-a")),
                    ], windows: [LiveTmuxWindow(id: "@81", session: "agentic-a")], preferredClaudeTasks: ["work-old"])), 1),
    ]
}
