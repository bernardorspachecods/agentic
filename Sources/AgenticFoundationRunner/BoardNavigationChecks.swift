import Foundation
import AgenticCore

/// `BoardNavigation.next`: each direction inside a column and across columns, the ends of a column and of the
/// board, empty columns skipped, index clamping, no selection, a selection that is gone, one card and no cards.
func boardNavigationChecks() -> [Outcome] {
    let board = [["a", "b", "c"], [], ["d"], ["e", "f"]]
    func move(_ from: String?, _ direction: BoardNavigation.Direction, _ columns: [[String]] = board) -> String? {
        BoardNavigation.next(from: from, direction: direction, columns: columns)
    }
    var outcomes = [Outcome]()
    outcomes.append(expectEqual("board navigation: down moves to the next card in the column", move("a", .down), "b"))
    outcomes.append(expectEqual("board navigation: up moves to the previous card in the column", move("c", .up), "b"))
    outcomes.append(expectEqual("board navigation: down stops at the last card of a column", move("c", .down), nil))
    outcomes.append(expectEqual("board navigation: up stops at the first card of a column", move("a", .up), nil))
    outcomes.append(expectEqual("board navigation: right moves to the same index of the next non-empty column", move("a", .right), "d"))
    outcomes.append(expectEqual("board navigation: left moves back to the previous non-empty column", move("d", .left), "a"))
    outcomes.append(expectEqual("board navigation: right clamps to the last card of a shorter column", move("c", .right), "d"))
    outcomes.append(expectEqual("board navigation: right keeps the row of a longer column target", move("d", .right), "e"))
    outcomes.append(expectEqual("board navigation: left clamps to the last card of a shorter column",
                                BoardNavigation.next(from: "e", direction: .left, columns: [["a"], ["b", "c"], ["d", "e"]]), "c"))
    outcomes.append(expectEqual("board navigation: right stops at the last column", move("e", .right), nil))
    outcomes.append(expectEqual("board navigation: left stops at the first column", move("a", .left), nil))
    outcomes.append(expectEqual("board navigation: an empty column between two cards is skipped",
                                move("a", .right, [["a"], [], ["c"]]), "c"))
    outcomes.append(expectEqual("board navigation: right skips several empty columns",
                                move("a", .right, [["a"], [], [], ["d"]]), "d"))
    outcomes.append(expectEqual("board navigation: no card to the side when every other column is empty",
                                move("a", .right, [["a"], [], []]), nil))
    for direction in BoardNavigation.Direction.allCases {
        outcomes.append(expectEqual("board navigation: no selection, \(direction) selects the first card of the first non-empty column",
                                    move(nil, direction, [[], ["x", "y"], ["z"]]), "x"))
        outcomes.append(expectEqual("board navigation: a selection no column shows, \(direction) selects the first card",
                                    move("gone", direction, [[], ["x", "y"], ["z"]]), "x"))
    }
    outcomes.append(expectEqual("board navigation: no selection and no cards gives nil",
                                BoardNavigation.next(from: nil, direction: .down, columns: [[], [], [], []]), nil))
    outcomes.append(expectEqual("board navigation: no columns at all gives nil",
                                BoardNavigation.next(from: nil, direction: .right, columns: []), nil))
    outcomes.append(expectEqual("board navigation: a single card has no neighbor in any direction",
                                BoardNavigation.Direction.allCases.map { move("only", $0, [["only"]]) }, [nil, nil, nil, nil]))
    outcomes.append(expectEqual("board navigation: a single card is selected from nothing",
                                move(nil, .up, [["only"]]), "only"))
    outcomes.append(expectEqual("board navigation: a selection that is gone and no cards gives nil",
                                move("gone", .down, [[], []]), nil))
    return outcomes
}
