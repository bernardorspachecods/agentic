import Foundation
import AgenticCore

/// `BoardActions.dropAction`, `deleteAction` and `isDraggable`: every item kind and status against every column.
/// A drop starts a to-do or backlog entry on Working, and enters the merge queue on To be merged for a card whose
/// menu offers Add to To be merged. An officially idle Claude card can also enter from Working. The trash zone
/// accepts only a card that offers Delete.
func boardGestureChecks() -> [Outcome] {
    let window = #"{"tmux_window": "@3"}"#
    let items: [(name: String, item: BoardItem, onWorking: BoardAction?, onToMerge: BoardAction?)] = [
        ("to-do", .task(boardTask("t", status: "todo")), .start, nil),
        ("working with a window", .task(boardTask("w", status: "working", session: window)), nil, nil),
        ("working without a window", .task(boardTask("n", status: "working")), nil, nil),
        ("working with attention", .task(boardTask("a", status: "working", attention: boardAttention, session: window)), nil, .enterMerge),
        ("to-merge", .task(boardTask("m", status: "to-merge", session: window)), nil, nil),
        ("to-merge whose merge failed", .task(boardTask("x", status: "to-merge", attention: boardMergeFailed, session: window)), nil, .enterMerge),
        ("review with a window", .task(boardTask("r", status: "review", session: window)), nil, .enterMerge),
        ("review without a window", .task(boardTask("q", status: "review")), nil, nil),
        ("failed with a window", .task(boardTask("f", status: "failed", session: window)), .start, nil),
        ("failed without a window", .task(boardTask("g", status: "failed")), .start, nil),
        ("legacy done", .task(boardTask("d", status: "done")), nil, nil),
        ("backlog", .backlog(repoPath: boardFolder("a"), entry: BacklogEntry(file: "b.md", heading: "H", body: "", key: "k")), .start, nil),
    ]
    var outcomes = [Outcome]()
    for entry in items {
        for column in BoardColumnKind.allCases {
            let expected: BoardAction?
            switch column {
            case .working: expected = entry.onWorking
            case .toMerge: expected = entry.onToMerge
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
    for entry in items {
        let menuEnters = BoardActions.all(for: entry.item).contains(.enterMerge)
        outcomes.append(expectEqual(
            "board sync: \(entry.name) drops on To be merged exactly when its menu offers Add to To be merged",
            BoardActions.dropAction(for: entry.item, onColumn: .toMerge) != nil, menuEnters
        ))
    }
    outcomes.append(expectEqual("board drop: a to-do on the trash zone deletes", BoardActions.deleteAction(for: items[0].item), .delete))
    outcomes.append(expectEqual("board drop: a failed task on the trash zone deletes", BoardActions.deleteAction(for: items[8].item), .delete))
    outcomes.append(expectEqual("board drop: a legacy done task on the trash zone is refused", BoardActions.deleteAction(for: items[10].item), nil))
    outcomes.append(expectEqual("board drop: a to-merge task is not dropped back on Working; leaving stays in the menu",
                                BoardActions.dropAction(for: items[4].item, onColumn: .working), nil))
    outcomes.append(expectEqual("board drop: a working task is not deletable", BoardActions.deleteAction(for: items[1].item), nil))
    let idleClaude = BoardItem.task(boardTask("idle", status: "working", session: window)
        .showing(attention: nil, claudeStatus: .idle))
    let busyClaude = BoardItem.task(boardTask("busy", status: "working", session: window)
        .showing(attention: nil, claudeStatus: .busy))
    outcomes.append(expectEqual("board drop: officially idle Claude can enter from Working",
                                BoardActions.dropAction(for: idleClaude, onColumn: .toMerge), .enterMerge))
    outcomes.append(expectEqual("board drop: busy Claude cannot enter from Working",
                                BoardActions.dropAction(for: busyClaude, onColumn: .toMerge), nil))
    outcomes.append(expectEqual("board draggable: officially idle Claude can drag from Working",
                                BoardActions.isDraggable(idleClaude, inColumn: .working), true))
    outcomes.append(expectEqual("board draggable: busy Claude cannot drag from Working",
                                BoardActions.isDraggable(busyClaude, inColumn: .working), false))
    outcomes.append(expectEqual("board drop: a to-merge task is not deletable", BoardActions.deleteAction(for: items[4].item), nil))
    outcomes.append(expectEqual("board drop: a review task is not deletable", BoardActions.deleteAction(for: items[6].item), nil))
    outcomes.append(expectEqual("board drop: a backlog entry is not deletable", BoardActions.deleteAction(for: items[11].item), nil))
    return outcomes + boardDraggableChecks()
}

/// `BoardActions.isDraggable`: every item kind against every column. The To-do column drags a to-do or backlog entry
/// (to Working) or a to-do (to the trash zone). The Needs you column drags a card that can enter the queue; no other
/// column drags anything.
private func boardDraggableChecks() -> [Outcome] {
    let window = #"{"tmux_window": "@3"}"#
    let items: [(name: String, item: BoardItem, draggableInTodo: Bool, draggableInNeedsYou: Bool)] = [
        ("to-do", .task(boardTask("t", status: "todo")), true, false),
        ("working with a window", .task(boardTask("w", status: "working", session: window)), false, false),
        ("working without a window", .task(boardTask("n", status: "working")), false, false),
        ("working with attention", .task(boardTask("a", status: "working", attention: boardAttention, session: window)), false, true),
        ("to-merge", .task(boardTask("m", status: "to-merge", session: window)), false, false),
        ("to-merge whose merge failed", .task(boardTask("x", status: "to-merge", attention: boardMergeFailed, session: window)), false, true),
        ("review with a window", .task(boardTask("r", status: "review", session: window)), false, true),
        ("review without a window", .task(boardTask("q", status: "review")), false, false),
        ("failed with a window", .task(boardTask("f", status: "failed", session: window)), false, false),
        ("failed without a window", .task(boardTask("g", status: "failed")), false, false),
        ("legacy done", .task(boardTask("d", status: "done")), false, false),
        ("backlog", .backlog(repoPath: boardFolder("a"), entry: BacklogEntry(file: "b.md", heading: "H", body: "", key: "k")), true, false),
    ]
    return items.flatMap { entry in
        BoardColumnKind.allCases.map { column in
            let expected: Bool
            switch column {
            case .todo: expected = entry.draggableInTodo
            case .needsYou: expected = entry.draggableInNeedsYou
            case .working, .toMerge: expected = false
            }
            return expectEqual("board draggable: \(entry.name) in \(column)",
                               BoardActions.isDraggable(entry.item, inColumn: column), expected)
        }
    }
}
