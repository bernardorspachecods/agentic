import Foundation
import AgenticCore

private func boardEntry(_ heading: String, file: String = "backlog.md") -> BacklogEntry {
    BacklogEntry(file: file, heading: heading, body: "", key: "backlog:\(file)#\(heading)")
}

/// The ids of a column, in order; a backlog item is named by its entry's heading.
private func names(_ items: [BoardItem]) -> [String] {
    items.map { item in
        switch item {
        case .task(let task): return task.id
        case .backlog(_, let entry): return "entry:" + entry.heading
        }
    }
}

/// The board derivation: columns by status (Failed included), backlog order, hiding of started entries
/// by folder, and the done order.
func boardColumnsChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    let tasks = [
        boardTask("t-todo", status: "todo"),
        boardTask("t-working", status: "working"),
        boardTask("t-review", status: "review"),
        boardTask("t-failed", status: "failed"),
        boardTask("t-done", status: "done"),
    ]
    let columns = BoardColumns.build(tasks: tasks, backlog: [:])
    outcomes.append(expectEqual("board columns: todo holds the todo task", names(columns.todo), ["t-todo"]))
    outcomes.append(expectEqual("board columns: working holds the working task", names(columns.working), ["t-working"]))
    outcomes.append(expectEqual("board columns: review holds the review task", names(columns.review), ["t-review"]))
    outcomes.append(expectEqual("board columns: failed holds the failed task", names(columns.failed), ["t-failed"]))
    outcomes.append(expectEqual("board columns: done holds the done task", names(columns.done), ["t-done"]))

    let mixed = BoardColumns.build(
        tasks: [boardTask("first", status: "todo"), boardTask("second", status: "todo")],
        backlog: [boardFolder("b"): [boardEntry("B1")], boardFolder("a"): [boardEntry("A1"), boardEntry("A2")]]
    )
    outcomes.append(expectEqual("board columns: todo tasks first, then backlog by folder path, in file order",
                                names(mixed.todo), ["first", "second", "entry:A1", "entry:A2", "entry:B1"]))
    outcomes.append(expectEqual("board columns: backlog entries appear only in todo",
                                names(mixed.working + mixed.review + mixed.failed + mixed.done), []))

    let hidden = BoardColumns.build(
        tasks: [
            boardTask("started-working", status: "working", source: "backlog:backlog.md#A1"),
            boardTask("started-failed", status: "failed", source: "backlog:backlog.md#A2"),
            boardTask("started-done", status: "done", source: "backlog:backlog.md#A3"),
        ],
        backlog: [boardFolder("a"): [boardEntry("A1"), boardEntry("A2"), boardEntry("A3"), boardEntry("A4")]]
    )
    outcomes.append(expectEqual("board columns: a started entry is hidden in any status, Failed included",
                                names(hidden.todo), ["entry:A4"]))

    let otherFolder = BoardColumns.build(
        tasks: [boardTask("started", repo: boardFolder("a"), status: "working", source: "backlog:backlog.md#A1")],
        backlog: [boardFolder("b"): [boardEntry("A1")]]
    )
    outcomes.append(expectEqual("board columns: a start hides the entry only in the same folder",
                                names(otherFolder.todo), ["entry:A1"]))

    let spelled = BoardColumns.build(
        tasks: [boardTask("started", repo: boardFolder("a") + "/", status: "working", source: "backlog:backlog.md#A1")],
        backlog: [boardFolder("a"): [boardEntry("A1"), boardEntry("A2")]]
    )
    outcomes.append(expectEqual("board columns: folders match whatever spelling the task carries",
                                names(spelled.todo), ["entry:A2"]))

    let doneOrder = BoardColumns.build(
        tasks: [
            boardTask("old", status: "done", updated: 1),
            boardTask("new", status: "done", updated: 3),
            boardTask("middle", status: "done", updated: 2),
            boardTask("tie-first", status: "done", updated: 0),
            boardTask("tie-second", status: "done", updated: 0),
        ],
        backlog: [:]
    )
    outcomes.append(expectEqual("board columns: done is newest first, equal times keep the given order",
                                names(doneOrder.done), ["new", "middle", "old", "tie-first", "tie-second"]))

    let workingOrder = BoardColumns.build(
        tasks: [boardTask("late", status: "working", updated: 9), boardTask("early", status: "working", updated: 1)],
        backlog: [:]
    )
    outcomes.append(expectEqual("board columns: working keeps the order given",
                                names(workingOrder.working), ["late", "early"]))

    outcomes.append(expectEqual("board columns: a task's repo path is its item's folder",
                                BoardItem.task(boardTask("x", repo: boardFolder("a"), status: "todo")).repoPath,
                                boardFolder("a")))
    outcomes.append(expect("board columns: a task and an entry have different ids",
                           BoardItem.task(boardTask("x", status: "todo")).id
                               != BoardItem.backlog(repoPath: "x", entry: boardEntry("x")).id))
    outcomes.append(expectEqual("board columns: no tasks and no backlog gives empty columns",
                                BoardColumns.build(tasks: [], backlog: [:]),
                                BoardColumns(todo: [], working: [], review: [], failed: [], done: [])))
    return outcomes
}
