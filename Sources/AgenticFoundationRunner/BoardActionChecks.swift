import Foundation
import AgenticCore

/// `BoardActions`: the actions and the primary button of each kind and status. A to-merge task offers Take out of
/// To be merged, and a failed task can be started again.
func boardActionChecks() -> [Outcome] {
    let session = #"{"tmux_window": "@3"}"#
    let todo = BoardItem.task(boardTask("t", status: "todo", session: session))
    let working = BoardItem.task(boardTask("w", status: "working", session: session))
    let idleClaude = BoardItem.task(boardTask("idle", status: "working", session: session)
        .showing(attention: nil, claudeStatus: .idle))
    let busyClaude = BoardItem.task(boardTask("busy", status: "working", session: session)
        .showing(attention: nil, claudeStatus: .busy))
    let workingNoWindow = BoardItem.task(boardTask("n", status: "working"))
    let workingAttention = BoardItem.task(boardTask("a", status: "working", attention: boardAttention, session: session))
    let toMerge = BoardItem.task(boardTask("m", status: "to-merge", session: session))
    let review = BoardItem.task(boardTask("r", status: "review", session: session))
    let failedMerge = BoardItem.task(boardTask("x", status: "to-merge", attention: boardMergeFailed, session: session))
    let failed = BoardItem.task(boardTask("f", status: "failed", session: session))
    let done = BoardItem.task(boardTask("d", status: "done", session: session))
    let backlog = BoardItem.backlog(repoPath: boardFolder("a"), entry: BacklogEntry(file: "b.md", heading: "H", body: "", key: "k"))
    return [
        expectEqual("board actions: a to-do offers Start and Delete", BoardActions.all(for: todo), [.start, .delete]),
        expectEqual("board actions: a to-do's primary is Start", BoardActions.primary(for: todo), .start),
        expectEqual("board actions: a working task with a window offers Show Window and Add to To be merged",
                    BoardActions.all(for: working), [.showWindow, .enterMerge]),
        expectEqual("board actions: a working task that needs attention offers Show Window and Add to To be merged",
                    BoardActions.all(for: workingAttention), [.showWindow, .enterMerge]),
        expectEqual("board actions: a working task without a window offers nothing",
                    BoardActions.all(for: workingNoWindow), []),
        expectEqual("board actions: a working task's primary is Show Window", BoardActions.primary(for: working), .showWindow),
        expectEqual("board actions: a Claude-idle working task offers the same as any working task",
                    BoardActions.all(for: idleClaude), [.showWindow, .enterMerge]),
        expectEqual("board actions: a Claude-busy working task offers the same as any working task",
                    BoardActions.all(for: busyClaude), [.showWindow, .enterMerge]),
        expectEqual("board actions: a to-merge task offers Show Window and Take out of To be merged",
                    BoardActions.all(for: toMerge), [.showWindow, .leaveMerge]),
        expectEqual("board actions: a to-merge task's primary is Show Window", BoardActions.primary(for: toMerge), .showWindow),
        expectEqual("board actions: a review task offers Show Window and Add to To be merged",
                    BoardActions.all(for: review), [.showWindow, .enterMerge]),
        expectEqual("board actions: a to-merge task whose merge failed offers Add to To be merged again",
                    BoardActions.all(for: failedMerge), [.showWindow, .enterMerge, .leaveMerge]),
        expectEqual("board actions: a review task's primary is Show Window", BoardActions.primary(for: review), .showWindow),
        expectEqual("board actions: a failed task offers Start, Show Window and Delete",
                    BoardActions.all(for: failed), [.start, .showWindow, .delete]),
        expectEqual("board actions: a failed task's primary is Start", BoardActions.primary(for: failed), .start),
        expectEqual("board actions: a legacy done task offers nothing", BoardActions.all(for: done), []),
        expectEqual("board actions: a legacy done task has no primary", BoardActions.primary(for: done), nil),
        expectEqual("board actions: a backlog entry offers only Start", BoardActions.all(for: backlog), [.start]),
        expectEqual("board actions: a backlog entry's primary is Start", BoardActions.primary(for: backlog), .start),
    ] + boardActionsWithoutWindowChecks() + boardMenuChecks()
}

/// `BoardActions.menu`: every kind and status, with and without a window id, lists the actions the primary
/// button does not show, so the menu never repeats the button.
private func boardMenuChecks() -> [Outcome] {
    let withWindow = #"{"tmux_window": "@3"}"#
    let withoutWindow = #"{"tmux_window": null}"#
    let backlog = BoardItem.backlog(repoPath: boardFolder("a"), entry: BacklogEntry(file: "b.md", heading: "H", body: "", key: "k"))
    let cases: [(name: String, item: BoardItem, menu: [BoardAction])] = [
        ("a backlog entry", backlog, []),
        ("a to-do", .task(boardTask("t", status: "todo", session: withWindow)), [.delete]),
        ("a working task with a window", .task(boardTask("w", status: "working", session: withWindow)), [.enterMerge]),
        ("a working task that needs attention, with a window",
         .task(boardTask("a", status: "working", attention: boardAttention, session: withWindow)), [.enterMerge]),
        ("a working task without a window", .task(boardTask("w", status: "working", session: withoutWindow)), []),
        ("a to-merge task with a window", .task(boardTask("m", status: "to-merge", session: withWindow)), [.leaveMerge]),
        ("a to-merge task without a window", .task(boardTask("m", status: "to-merge", session: withoutWindow)), [.leaveMerge]),
        ("a review task with a window", .task(boardTask("r", status: "review", session: withWindow)), [.enterMerge]),
        ("a to-merge task whose merge failed, with a window",
         .task(boardTask("x", status: "to-merge", attention: boardMergeFailed, session: withWindow)), [.enterMerge, .leaveMerge]),
        ("a review task without a window", .task(boardTask("r", status: "review", session: withoutWindow)), []),
        ("a failed task with a window", .task(boardTask("f", status: "failed", session: withWindow)), [.showWindow, .delete]),
        ("a failed task without a window", .task(boardTask("f", status: "failed", session: withoutWindow)), [.delete]),
        ("a legacy done task", .task(boardTask("d", status: "done", session: withWindow)), []),
        ("an ended task with a window", .task(boardTask("e", status: "ended", session: withWindow)), []),
    ]
    return cases.map { entry in
        expectEqual("board menu: \(entry.name) lists the actions the button does not show",
                    BoardActions.menu(for: entry.item), entry.menu)
    }
}

/// Without a window, Show Window and the merge queue's entry are never offered: the owner's message needs the window.
private func boardActionsWithoutWindowChecks() -> [Outcome] {
    let sessions = [
        ("no session", "null"),
        ("a null window", #"{"tmux_window": null}"#),
        ("an empty window", #"{"tmux_window": ""}"#),
    ]
    let cases: [(status: String, actions: [BoardAction], primary: BoardAction?)] = [
        ("working", [], nil),
        ("to-merge", [.leaveMerge], nil),
        ("review", [], nil),
        ("failed", [.start, .delete], .start),
    ]
    return sessions.flatMap { name, session in
        cases.flatMap { entry in
            let item = BoardItem.task(boardTask("t", status: entry.status, session: session))
            return [
                expectEqual("board actions: \(entry.status) with \(name) omits Show Window and the merge entry",
                            BoardActions.all(for: item), entry.actions),
                expectEqual("board actions: \(entry.status) with \(name) has the expected primary",
                            BoardActions.primary(for: item), entry.primary),
            ]
        }
    }
}
