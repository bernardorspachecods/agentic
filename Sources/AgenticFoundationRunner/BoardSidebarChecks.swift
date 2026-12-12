import AgenticCore

func boardSidebarChecks() -> [Outcome] {
    boardSearchChecks() + boardCountChecks()
}

private func boardSearchChecks() -> [Outcome] {
    let items = BoardItems.build(backlog: [boardFolder("a"): [
        boardEntry("Fix the Login page"),
        boardEntry("Unrelated", body: "The cache is stale"),
        boardEntry("Alpha", body: "beta gamma"),
        boardEntry("Café menu"),
    ]])
    func found(_ query: String) -> [String] {
        boardItemNames(BoardItems.matching(query, in: items))
    }
    return [
        expectEqual("board search: a blank query keeps every card", found(""), boardItemNames(items)),
        expectEqual("board search: a whitespace-only query keeps every card", found("  \t "), boardItemNames(items)),
        expectEqual("board search: a word found in the title matches", found("login"), ["Fix the Login page"]),
        expectEqual("board search: a word found in the body matches", found("stale"), ["Unrelated"]),
        expectEqual("board search: every word is required, in any order", found("stale cache"), ["Unrelated"]),
        expectEqual("board search: words of the title and the body are both found", found("alpha beta"), ["Alpha"]),
        expectEqual("board search: a word missing from both matches nothing", found("login missing"), []),
        expectEqual("board search: case is ignored", found("LOGIN"), ["Fix the Login page"]),
        expectEqual("board search: accents are ignored", found("cafe"), ["Café menu"]),
        expectEqual("board search: accents in the query match plain text", found("lógin"), ["Fix the Login page"]),
    ]
}

private func boardCountChecks() -> [Outcome] {
    let backlog = [
        boardFolder("a"): [boardEntry("A1"), boardEntry("A2")],
        boardFolder("b"): [boardEntry("B1")],
        boardFolder("c"): [],
    ]
    let counts = BoardItems.countByFolder(BoardItems.build(backlog: backlog))
    return [
        expectEqual("board counts: each folder counts its entries, and one without any has no count",
                    counts, [boardFolder("a"): 2, boardFolder("b"): 1]),
        expectEqual("board counts: no backlog gives no counts", BoardItems.countByFolder([]), [:]),
    ]
}
