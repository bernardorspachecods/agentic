import Foundation
import AgenticCore

/// `BoardActions`: the actions and the primary button of each kind and status. A failed task can be
/// started again and never offers Mark Done, since `bkf` refuses `done` from failed.
func boardActionChecks() -> [Outcome] {
    let todo = BoardItem.task(boardTask("t", status: "todo"))
    let working = BoardItem.task(boardTask("w", status: "working"))
    let review = BoardItem.task(boardTask("r", status: "review"))
    let failed = BoardItem.task(boardTask("f", status: "failed"))
    let done = BoardItem.task(boardTask("d", status: "done"))
    let backlog = BoardItem.backlog(repoPath: boardFolder("a"), entry: BacklogEntry(file: "b.md", heading: "H", body: "", key: "k"))
    return [
        expectEqual("board actions: a to-do offers Start and Delete", BoardActions.all(for: todo), [.start, .delete]),
        expectEqual("board actions: a to-do's primary is Start", BoardActions.primary(for: todo), .start),
        expectEqual("board actions: a working task offers Show Window and Mark Done",
                    BoardActions.all(for: working), [.showWindow, .markDone]),
        expectEqual("board actions: a working task's primary is Show Window", BoardActions.primary(for: working), .showWindow),
        expectEqual("board actions: a to-be-merged task offers Show Window and Mark Done",
                    BoardActions.all(for: review), [.showWindow, .markDone]),
        expectEqual("board actions: a failed task offers Start, Show Window and Delete, never Mark Done",
                    BoardActions.all(for: failed), [.start, .showWindow, .delete]),
        expectEqual("board actions: a failed task's primary is Start", BoardActions.primary(for: failed), .start),
        expectEqual("board actions: a done task offers only Delete", BoardActions.all(for: done), [.delete]),
        expectEqual("board actions: a done task has no primary", BoardActions.primary(for: done), nil),
        expectEqual("board actions: a backlog entry offers only Start", BoardActions.all(for: backlog), [.start]),
        expectEqual("board actions: a backlog entry's primary is Start", BoardActions.primary(for: backlog), .start),
    ]
}
