import Foundation
import AgenticCore

/// `BoardActions.dropAction`, `deleteAction` and `isDraggable`: every item kind and status against every column.
/// A drop starts only a to-do, backlog entry or failed task on Working; no column takes any other drop, so Done
/// takes none. `isDraggable` refuses every card of Working and Needs you, and a To-do or Done card drags only when
/// it has a drop target. The trash zone accepts only a card that offers Delete, never yields Delete from a column.
func boardGestureChecks() -> [Outcome] {
    let items: [(name: String, item: BoardItem, onWorking: BoardAction?, onDone: BoardAction?)] = [
        ("to-do", .task(boardTask("t", status: "todo")), .start, nil),
        ("working", .task(boardTask("w", status: "working")), nil, nil),
        ("review", .task(boardTask("r", status: "review")), nil, nil),
        ("failed", .task(boardTask("f", status: "failed")), .start, nil),
        ("done", .task(boardTask("d", status: "done")), nil, nil),
        ("backlog", .backlog(repoPath: boardFolder("a"), entry: BacklogEntry(file: "b.md", heading: "H", body: "", key: "k")), .start, nil),
    ]
    var outcomes = [Outcome]()
    for entry in items {
        for column in BoardColumnKind.allCases {
            let expected: BoardAction?
            switch column {
            case .working: expected = entry.onWorking
            case .done: expected = entry.onDone
            case .todo, .needsYou: expected = nil
            }
            outcomes.append(expectEqual(
                "board drop: \(entry.name) on \(column)",
                BoardActions.dropAction(for: entry.item, onColumn: column), expected
            ))
        }
        outcomes.append(expect(
            "board drop: \(entry.name) never yields Delete",
            BoardColumnKind.allCases.allSatisfy { BoardActions.dropAction(for: entry.item, onColumn: $0) != .delete }
        ))
        outcomes.append(expectEqual(
            "board drop: \(entry.name) on the trash zone",
            BoardActions.deleteAction(for: entry.item),
            BoardActions.all(for: entry.item).contains(.delete) ? .delete : nil
        ))
    }
    outcomes.append(expectEqual("board drop: a to-do on the trash zone deletes", BoardActions.deleteAction(for: items[0].item), .delete))
    outcomes.append(expectEqual("board drop: a done task on the trash zone deletes", BoardActions.deleteAction(for: items[4].item), .delete))
    outcomes.append(expectEqual("board drop: a failed task on the trash zone deletes", BoardActions.deleteAction(for: items[3].item), .delete))
    outcomes.append(expectEqual("board drop: a review task on Done is refused; Mark Done stays in the menu",
                                BoardActions.dropAction(for: items[2].item, onColumn: .done), nil))
    outcomes.append(expectEqual("board drop: a working task is not deletable", BoardActions.deleteAction(for: items[1].item), nil))
    outcomes.append(expectEqual("board drop: a review task is not deletable", BoardActions.deleteAction(for: items[2].item), nil))
    outcomes.append(expectEqual("board drop: a backlog entry is not deletable", BoardActions.deleteAction(for: items[5].item), nil))
    return outcomes + boardDraggableChecks()
}

/// `BoardActions.isDraggable`: every item kind against every column. Working and Needs you never drag; To-do
/// and Done drag only a card with a drop target (a drop on Working or a Delete on the trash zone).
private func boardDraggableChecks() -> [Outcome] {
    let items: [(name: String, item: BoardItem, todoAndDone: Bool)] = [
        ("to-do", .task(boardTask("t", status: "todo")), true),
        ("working", .task(boardTask("w", status: "working")), false),
        ("review", .task(boardTask("r", status: "review")), false),
        ("failed", .task(boardTask("f", status: "failed")), true),
        ("done", .task(boardTask("d", status: "done")), true),
        ("backlog", .backlog(repoPath: boardFolder("a"), entry: BacklogEntry(file: "b.md", heading: "H", body: "", key: "k")), true),
    ]
    return items.flatMap { entry in
        BoardColumnKind.allCases.map { column in
            let expected = (column == .todo || column == .done) && entry.todoAndDone
            return expectEqual("board draggable: \(entry.name) in \(column)",
                               BoardActions.isDraggable(entry.item, inColumn: column), expected)
        }
    }
}
