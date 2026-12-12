import AgenticCore

func boardItemNames(_ items: [BoardItem]) -> [String] {
    items.map(\.title)
}

func boardItemsChecks() -> [Outcome] {
    let items = BoardItems.build(
        backlog: [boardFolder("b"): [boardEntry("B1")], boardFolder("a"): [boardEntry("A1"), boardEntry("A2")]]
    )
    let spelled = BoardItems.build(
        backlog: [boardFolder("a"): [boardEntry("A1")], boardFolder("a") + "/": [boardEntry("A2")]]
    )
    let repo = Repo(id: "b", name: "B", path: boardFolder("b"))
    return [
        expectEqual("board items: entries by folder path, in file order", boardItemNames(items), ["A1", "A2", "B1"]),
        expectEqual("board items: two spellings of a folder are one folder",
                    Set(spelled.map(\.repoPath)), [boardFolder("a")]),
        expectEqual("board items: the same heading in two folders has two ids",
                    Set(BoardItems.build(backlog: [boardFolder("a"): [boardEntry("X")], boardFolder("b"): [boardEntry("X")]])
                        .map(\.id)).count, 2),
        expectEqual("board items: a repo keeps only its own entries",
                    boardItemNames(BoardItems.inRepo(repo.id, of: items, repos: [repo])), ["B1"]),
        expectEqual("board items: no backlog gives no items", BoardItems.build(backlog: [:]), []),
    ]
}
