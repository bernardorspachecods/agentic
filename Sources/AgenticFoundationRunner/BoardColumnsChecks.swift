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

/// The board derivation: placement, backlog order, hiding of started entries by folder, and the status mapping.
func boardColumnsChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    let tasks = [
        boardTask("t-todo", status: "todo"),
        boardTask("t-working", status: "working"),
        boardTask("t-failed", status: "failed"),
        boardTask("t-attended", status: "working", attention: boardAttention),
        boardTask("t-review", status: "review"),
        boardTask("t-done", status: "done"),
        boardTask("t-merge", status: "to-merge"),
        boardTask("t-merge-failed", status: "to-merge", attention: boardMergeFailed),
    ]
    let columns = BoardColumns.build(tasks: tasks, backlog: [:])
    outcomes.append(expectEqual("board columns: exactly three columns in display order",
                                BoardColumnKind.allCases, [.todo, .working, .toMerge]))
    outcomes.append(expectEqual("board columns: todo holds the todo task", boardItemNames(columns.todo), ["t-todo"]))
    outcomes.append(expectEqual("board columns: working holds the working tasks, with attention or legacy review, in listing order",
                                boardItemNames(columns.working), ["t-working", "t-attended", "t-review"]))
    outcomes.append(expectEqual("board columns: to be merged holds the to-merge tasks, a failed merge included",
                                boardItemNames(columns.toMerge), ["t-merge", "t-merge-failed"]))
    outcomes.append(expectEqual("board columns: a failed task and a legacy done task are on no card",
                                boardItemNames(columns.todo + columns.working + columns.toMerge).filter { $0 == "t-failed" || $0 == "t-done" },
                                []))
    outcomes.append(expectEqual("board columns: each column exposes its own cards in display order",
                                BoardColumnKind.allCases.map { boardItemNames(columns.items(in: $0)) },
                                [["t-todo"], ["t-working", "t-attended", "t-review"], ["t-merge", "t-merge-failed"]]))

    let mixed = BoardColumns.build(
        tasks: [boardTask("first", status: "todo"), boardTask("second", status: "todo")],
        backlog: [boardFolder("b"): [boardEntry("B1")], boardFolder("a"): [boardEntry("A1"), boardEntry("A2")]]
    )
    outcomes.append(expectEqual("board columns: todo tasks first, then backlog by folder path, in file order",
                                boardItemNames(mixed.todo), ["first", "second", "entry:A1", "entry:A2", "entry:B1"]))
    outcomes.append(expectEqual("board columns: backlog entries appear only in todo",
                                boardItemNames(mixed.working + mixed.toMerge), []))

    let hidden = BoardColumns.build(
        tasks: [
            boardTask("started-working", status: "working", source: "backlog:backlog.md#A1"),
            boardTask("started-failed", status: "failed", source: "backlog:backlog.md#A2"),
            boardTask("started-done", status: "done", source: "backlog:backlog.md#A3"),
        ],
        backlog: [boardFolder("a"): [boardEntry("A1"), boardEntry("A2"), boardEntry("A3"), boardEntry("A4")]]
    )
    outcomes.append(expectEqual("board columns: a started entry is hidden in any status, including failed and legacy done",
                                boardItemNames(hidden.todo), ["entry:A4"]))

    let otherFolder = BoardColumns.build(
        tasks: [boardTask("started", repo: boardFolder("a"), status: "working", source: "backlog:backlog.md#A1")],
        backlog: [boardFolder("b"): [boardEntry("A1")]]
    )
    outcomes.append(expectEqual("board columns: a start hides the entry only in the same folder",
                                boardItemNames(otherFolder.todo), ["entry:A1"]))

    let spelled = BoardColumns.build(
        tasks: [boardTask("started", repo: boardFolder("a") + "/", status: "working", source: "backlog:backlog.md#A1")],
        backlog: [boardFolder("a"): [boardEntry("A1"), boardEntry("A2")]]
    )
    outcomes.append(expectEqual("board columns: folders match whatever spelling the task carries",
                                boardItemNames(spelled.todo), ["entry:A2"]))

    let workingOrder = BoardColumns.build(
        tasks: [
            boardTask("late", status: "working", updated: "2026-11-20T10:00:09Z"),
            boardTask("early", status: "working", updated: "2026-11-20T10:00:01Z"),
        ],
        backlog: [:]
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
                                BoardColumns.build(tasks: [], backlog: [:]),
                                BoardColumns(todo: [], working: [], toMerge: [])))
    return outcomes + boardStatusMappingChecks() + boardUnitFoldingChecks()
}

/// `BoardColumns.column(for:)`: every status, with and without attention, and the legacy statuses.
private func boardStatusMappingChecks() -> [Outcome] {
    let cases: [(name: String, task: BkfTask, column: BoardColumnKind?)] = [
        ("a to-do", boardTask("a", status: "todo"), .todo),
        ("a working task", boardTask("b", status: "working"), .working),
        ("a working task with attention", boardTask("c", status: "working", attention: boardAttention), .working),
        ("a working task with a failed-merge reason", boardTask("c2", status: "working", attention: boardMergeFailed), .working),
        ("a to-merge task", boardTask("d", status: "to-merge"), .toMerge),
        ("a to-merge task whose merge failed", boardTask("e", status: "to-merge", attention: boardMergeFailed), .toMerge),
        ("a to-merge task with other attention", boardTask("f", status: "to-merge", attention: boardAttention), .toMerge),
        ("a failed task", boardTask("g", status: "failed"), nil),
        ("a failed task with attention", boardTask("g2", status: "failed", attention: boardAttention), nil),
        ("a legacy review task", boardTask("h", status: "review"), .working),
        ("a legacy done task", boardTask("i", status: "done"), nil),
        ("an ended task", boardTask("j", status: "ended"), nil),
        ("an ended task with attention", boardTask("j2", status: "ended", attention: boardAttention), nil),
    ]
    return cases.map { entry in
        expectEqual("board status: \(entry.name) is placed as expected",
                    BoardColumns.column(for: entry.task), entry.column)
    }
}

private func boardUnitFoldingChecks() -> [Outcome] {
    let otherRepo = Repo(id: "other", name: "Other", path: boardFolder("b"))
    let parent = boardTask("parent", status: "working", kind: "handoff")
    let statuses = ["todo", "working", "to-merge", "review", "failed", "done", "ended"]
    let units = statuses.map { status in
        boardTask("unit-\(status)", repo: otherRepo.path, status: status, source: "backlog:backlog.md#Started",
                  kind: "unit", parent: parent.id)
    }
    let otherChild = boardTask("handoff", repo: otherRepo.path, status: "todo", kind: "handoff", parent: parent.id)
    let parentless = boardTask("parentless", status: "working", kind: "unit")
    let columns = BoardColumns.build(
        tasks: units + [parent, otherChild, parentless], backlog: [otherRepo.path: [boardEntry("Started")]]
    )
    let withoutParent = BoardColumns.build(tasks: units, backlog: [:])
    return [
        expectEqual("board columns: folded units are absent from every list but still hide started backlog entries",
                    columns, BoardColumns(todo: [.task(otherChild)], working: [.task(parent), .task(parentless)],
                                          toMerge: [])),
        expectEqual("board columns: selecting a unit's repo keeps it folded when its parent is in another repo",
                    columns.filtered(forRepoID: otherRepo.id, in: [otherRepo]),
                    BoardColumns(todo: [.task(otherChild)], working: [], toMerge: [])),
        expectEqual("board columns: units whose parent is missing are placed by status",
                    withoutParent, BoardColumns(todo: [.task(units[0])], working: [.task(units[1]), .task(units[3])],
                                                toMerge: [.task(units[2])])),
    ]
}
