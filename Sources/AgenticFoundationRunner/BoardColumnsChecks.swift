import Foundation
import AgenticCore

/// The ids of a column, in order; a backlog item is named by its entry's heading.
func boardItemNames(_ items: [BoardItem]) -> [String] {
    items.map { item in
        switch item {
        case .task(let task): return task.id
        case .backlog(_, let entry): return "entry:" + entry.heading
        }
    }
}

/// The board derivation: placement, backlog order, hiding of started entries by folder, and the Done split.
func boardColumnsChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    let tasks = [
        boardTask("t-todo", status: "todo"),
        boardTask("t-working", status: "working"),
        boardTask("t-failed", status: "failed"),
        boardTask("t-attended", status: "working", attention: boardAttention),
        boardTask("t-review", status: "review"),
        boardTask("t-done", status: "done"),
    ]
    let columns = BoardColumns.build(tasks: tasks, backlog: [:], now: boardNow)
    outcomes.append(expectEqual("board columns: exactly four columns in display order",
                                BoardColumnKind.allCases, [.todo, .working, .needsYou, .done]))
    outcomes.append(expectEqual("board columns: todo holds the todo task", boardItemNames(columns.todo), ["t-todo"]))
    outcomes.append(expectEqual("board columns: working holds the working task without attention",
                                boardItemNames(columns.working), ["t-working"]))
    outcomes.append(expectEqual("board columns: needs you holds attended working, review and failed in listing order",
                                boardItemNames(columns.needsYou), ["t-failed", "t-attended", "t-review"]))
    outcomes.append(expectEqual("board columns: done holds the done task", boardItemNames(columns.done), ["t-done"]))
    outcomes.append(expectEqual("board columns: each column exposes its own cards in display order",
                                BoardColumnKind.allCases.map { boardItemNames(columns.items(in: $0)) },
                                [["t-todo"], ["t-working"], ["t-failed", "t-attended", "t-review"], ["t-done"]]))

    let mixed = BoardColumns.build(
        tasks: [boardTask("first", status: "todo"), boardTask("second", status: "todo")],
        backlog: [boardFolder("b"): [boardEntry("B1")], boardFolder("a"): [boardEntry("A1"), boardEntry("A2")]],
        now: boardNow
    )
    outcomes.append(expectEqual("board columns: todo tasks first, then backlog by folder path, in file order",
                                boardItemNames(mixed.todo), ["first", "second", "entry:A1", "entry:A2", "entry:B1"]))
    outcomes.append(expectEqual("board columns: backlog entries appear only in todo",
                                boardItemNames(mixed.working + mixed.needsYou + mixed.done + mixed.doneOlder), []))

    let hidden = BoardColumns.build(
        tasks: [
            boardTask("started-working", status: "working", source: "backlog:backlog.md#A1"),
            boardTask("started-failed", status: "failed", source: "backlog:backlog.md#A2"),
            boardTask("started-done", status: "done", source: "backlog:backlog.md#A3"),
        ],
        backlog: [boardFolder("a"): [boardEntry("A1"), boardEntry("A2"), boardEntry("A3"), boardEntry("A4")]],
        now: boardNow
    )
    outcomes.append(expectEqual("board columns: a started entry is hidden in any status, including failed",
                                boardItemNames(hidden.todo), ["entry:A4"]))

    let otherFolder = BoardColumns.build(
        tasks: [boardTask("started", repo: boardFolder("a"), status: "working", source: "backlog:backlog.md#A1")],
        backlog: [boardFolder("b"): [boardEntry("A1")]], now: boardNow
    )
    outcomes.append(expectEqual("board columns: a start hides the entry only in the same folder",
                                boardItemNames(otherFolder.todo), ["entry:A1"]))

    let spelled = BoardColumns.build(
        tasks: [boardTask("started", repo: boardFolder("a") + "/", status: "working", source: "backlog:backlog.md#A1")],
        backlog: [boardFolder("a"): [boardEntry("A1"), boardEntry("A2")]], now: boardNow
    )
    outcomes.append(expectEqual("board columns: folders match whatever spelling the task carries",
                                boardItemNames(spelled.todo), ["entry:A2"]))

    let workingOrder = BoardColumns.build(
        tasks: [
            boardTask("late", status: "working", updated: "2026-11-20T10:00:09Z"),
            boardTask("early", status: "working", updated: "2026-11-20T10:00:01Z"),
        ],
        backlog: [:], now: boardNow
    )
    outcomes.append(expectEqual("board columns: working keeps the order given",
                                boardItemNames(workingOrder.working), ["late", "early"]))

    outcomes.append(expectEqual("board columns: a task's repo path is its item's folder",
                                BoardItem.task(boardTask("x", repo: boardFolder("a"), status: "todo")).repoPath,
                                boardFolder("a")))
    outcomes.append(expect("board columns: a task and an entry have different ids",
                           BoardItem.task(boardTask("x", status: "todo")).id
                               != BoardItem.backlog(repoPath: "x", entry: boardEntry("x")).id))
    outcomes.append(expectEqual("board columns: no tasks and no backlog gives empty columns",
                                BoardColumns.build(tasks: [], backlog: [:], now: boardNow),
                                BoardColumns(todo: [], working: [], needsYou: [], done: [], doneOlder: [])))
    return outcomes + boardDoneOrderChecks() + boardUnitFoldingChecks()
}

private func boardDoneOrderChecks() -> [Outcome] {
    let columns = BoardColumns.build(
        tasks: [
            boardTask("old", status: "done", updated: "2026-11-18T10:00:00Z"),
            boardTask("tie-first", status: "done", updated: "2026-11-20T10:00:02Z"),
            boardTask("invalid", status: "done", updated: "unparseable"),
            boardTask("new", status: "done", updated: "2026-11-21T10:00:00Z"),
            boardTask("outside-cutoff", status: "done", updated: "2026-11-20T09:59:59Z"),
            boardTask("tie-second", status: "done", updated: "2026-11-20T10:00:02Z"),
            boardTask("inside-cutoff", status: "done", updated: "2026-11-20T10:00:01Z"),
            boardTask("at-cutoff", status: "done"),
            boardTask("future", status: "done", updated: "2026-11-21T10:00:01Z"),
        ],
        backlog: [:], now: boardNow
    )
    return [
        expectEqual("board columns: recent Done is newest first, with stable ties and an inclusive cutoff",
                    boardItemNames(columns.done), ["new", "tie-first", "tie-second", "inside-cutoff", "at-cutoff"]),
        expectEqual("board columns: older Done is newest first, with unparseable times last",
                    boardItemNames(columns.doneOlder), ["future", "outside-cutoff", "old", "invalid"]),
        expectEqual("board columns: the Done column exposes only recent cards",
                    columns.items(in: .done), columns.done),
    ]
}

private func boardUnitFoldingChecks() -> [Outcome] {
    let otherRepo = Repo(id: "other", name: "Other", path: boardFolder("b"))
    let parent = boardTask("parent", status: "working", kind: "handoff")
    let units = ["todo", "working", "review", "failed", "done"].map { status in
        boardTask("unit-\(status)", repo: otherRepo.path, status: status, source: "backlog:backlog.md#Started",
                  kind: "unit", parent: parent.id)
    }
    let otherChild = boardTask("handoff", repo: otherRepo.path, status: "todo", kind: "handoff", parent: parent.id)
    let parentless = boardTask("parentless", status: "working", kind: "unit")
    let columns = BoardColumns.build(
        tasks: units + [parent, otherChild, parentless], backlog: [otherRepo.path: [boardEntry("Started")]], now: boardNow
    )
    let withoutParent = BoardColumns.build(tasks: units, backlog: [:], now: boardNow)
    return [
        expectEqual("board columns: folded units are absent from every list but still hide started backlog entries",
                    columns, BoardColumns(todo: [.task(otherChild)], working: [.task(parent), .task(parentless)],
                                          needsYou: [], done: [], doneOlder: [])),
        expectEqual("board columns: selecting a unit's repo keeps it folded when its parent is in another repo",
                    columns.filtered(forRepoID: otherRepo.id, in: [otherRepo]),
                    BoardColumns(todo: [.task(otherChild)], working: [], needsYou: [], done: [], doneOlder: [])),
        expectEqual("board columns: units whose parent is missing are placed by status",
                    withoutParent, BoardColumns(todo: [.task(units[0])], working: [.task(units[1])],
                                                needsYou: [.task(units[2]), .task(units[3])],
                                                done: [.task(units[4])], doneOlder: [])),
    ]
}
