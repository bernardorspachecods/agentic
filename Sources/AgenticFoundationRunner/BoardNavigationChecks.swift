import AgenticCore

func boardNavigationChecks() -> [Outcome] {
    let cards = ["a", "b", "c"]
    func move(_ from: String?, _ direction: BoardNavigation.Direction, _ ids: [String] = cards) -> String? {
        BoardNavigation.next(from: from, direction: direction, ids: ids)
    }
    var outcomes = [
        expectEqual("board navigation: down moves to the next card", move("a", .down), "b"),
        expectEqual("board navigation: up moves to the previous card", move("c", .up), "b"),
        expectEqual("board navigation: down stops at the last card", move("c", .down), nil),
        expectEqual("board navigation: up stops at the first card", move("a", .up), nil),
    ]
    for direction in BoardNavigation.Direction.allCases {
        outcomes += [
            expectEqual("board navigation: no selection, \(direction) selects the first card", move(nil, direction), "a"),
            expectEqual("board navigation: a card no longer shown, \(direction) selects the first card", move("gone", direction), "a"),
            expectEqual("board navigation: no cards, \(direction) selects nothing", move(nil, direction, []), nil),
        ]
    }
    return outcomes
}
