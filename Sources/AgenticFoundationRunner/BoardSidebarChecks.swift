import Foundation
import AgenticCore

private func sidebarEntry(_ heading: String, body: String = "", file: String = "backlog.md") -> BacklogEntry {
    BacklogEntry(file: file, heading: heading, body: body, key: "backlog:\(file)#\(heading)")
}

/// The ids of the cards in a set of columns, in column order; a backlog card is named by its heading.
private func cardNames(_ columns: BoardColumns) -> [String] {
    (columns.todo + columns.working + columns.review + columns.failed + columns.done).map { item in
        switch item {
        case .task(let task): return task.id
        case .backlog(_, let entry): return "entry:" + entry.heading
        }
    }
}

/// The board's card search (`BoardColumns.filtered`) and the sidebar's counts (`BoardCounts`, keyed by folder).
func boardSidebarChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    let columns = BoardColumns.build(
        tasks: [
            boardTask("title-hit", title: "Fix the Login page", status: "todo"),
            boardTask("body-hit", title: "Unrelated", body: "The cache is stale", status: "working"),
            boardTask("both-words-split", title: "Alpha", body: "beta gamma", status: "review"),
            boardTask("failed-hit", title: "Broke on login", status: "failed"),
            boardTask("miss", title: "Nothing here", body: "plain", status: "done"),
        ],
        backlog: [boardFolder("a"): [sidebarEntry("Backlog login", body: "a CACHE entry")]]
    )

    outcomes.append(expectEqual("board search: a blank query keeps every card",
                                cardNames(columns.filtered(matching: "")), cardNames(columns)))
    outcomes.append(expectEqual("board search: a whitespace-only query keeps every card",
                                cardNames(columns.filtered(matching: "  \t ")), cardNames(columns)))
    outcomes.append(expectEqual("board search: a word found in the title matches",
                                cardNames(columns.filtered(matching: "login")),
                                ["title-hit", "entry:Backlog login", "failed-hit"]))
    outcomes.append(expectEqual("board search: a word found in the body matches",
                                cardNames(columns.filtered(matching: "stale")), ["body-hit"]))
    outcomes.append(expectEqual("board search: every word is required, in any order",
                                cardNames(columns.filtered(matching: "cache stale")), ["body-hit"]))
    outcomes.append(expectEqual("board search: words of the title and the body are both found",
                                cardNames(columns.filtered(matching: "alpha beta")), ["both-words-split"]))
    outcomes.append(expectEqual("board search: a word missing from both matches nothing",
                                cardNames(columns.filtered(matching: "login missing")), []))
    outcomes.append(expectEqual("board search: case is ignored",
                                cardNames(columns.filtered(matching: "LOGIN")),
                                ["title-hit", "entry:Backlog login", "failed-hit"]))
    outcomes.append(expectEqual("board search: accents are ignored",
                                cardNames(BoardColumns.build(
                                    tasks: [boardTask("cafe", title: "Café menu", status: "todo")],
                                    backlog: [:]).filtered(matching: "cafe")), ["cafe"]))
    outcomes.append(expectEqual("board search: accents in the query match plain text",
                                cardNames(BoardColumns.build(
                                    tasks: [boardTask("plain", title: "cafe menu", status: "todo")],
                                    backlog: [:]).filtered(matching: "café")), ["plain"]))
    outcomes.append(expectEqual("board search: a backlog entry matches on its body",
                                cardNames(columns.filtered(matching: "cache")),
                                ["entry:Backlog login", "body-hit"]))
    let doneSearch = columns.filtered(matching: "plain")
    outcomes.append(expectEqual("board search: all five columns are filtered",
                                cardNames(doneSearch), ["miss"]))
    outcomes.append(expect("board search: the filter leaves the other columns empty",
                           doneSearch.todo.isEmpty && doneSearch.working.isEmpty && doneSearch.review.isEmpty
                               && doneSearch.failed.isEmpty))

    let started = [
        boardTask("started", repo: boardFolder("a"), title: "Started", status: "working", source: "backlog:backlog.md#A1"),
        boardTask("todo-b", repo: boardFolder("b"), title: "B task", status: "todo"),
        boardTask("review-a", repo: boardFolder("a"), title: "A review", status: "review"),
        boardTask("done-a", repo: boardFolder("a"), title: "A done", status: "done"),
        boardTask("done-b", repo: boardFolder("b"), title: "B done", status: "done"),
    ]
    let counts = BoardCounts.perRepo(
        tasks: started,
        backlog: [boardFolder("a"): [sidebarEntry("A1"), sidebarEntry("A2")], boardFolder("c"): []]
    )
    outcomes.append(expectEqual("board counts: each column is counted per folder",
                                counts[boardFolder("a")], RepoCount(todo: 1, working: 1, review: 1, done: 1)))
    outcomes.append(expectEqual("board counts: open cards are To-do, Working, To be merged and Failed per folder",
                                counts[boardFolder("a")]?.open, 3))
    outcomes.append(expectEqual("board counts: a started backlog entry counts once, as its task",
                                counts[boardFolder("a")]?.todo, 1))
    outcomes.append(expectEqual("board counts: a backlog entry not started counts in To-do",
                                BoardCounts.perRepo(tasks: [], backlog: [boardFolder("f"): [sidebarEntry("F1"), sidebarEntry("F2")]])[boardFolder("f")],
                                RepoCount(todo: 2, working: 0, review: 0)))
    outcomes.append(expectEqual("board counts: Done is counted apart from the open cards",
                                counts[boardFolder("b")], RepoCount(todo: 1, working: 0, review: 0, done: 1)))
    outcomes.append(expectEqual("board counts: Done is not part of the open count",
                                counts[boardFolder("b")]?.open, 1))
    outcomes.append(expectEqual("board counts: a folder with only Done cards counts them as done",
                                BoardCounts.perRepo(tasks: [boardTask("only-done", repo: boardFolder("g"), status: "done")],
                                                    backlog: [:])[boardFolder("g")],
                                RepoCount(todo: 0, working: 0, review: 0, done: 1)))
    outcomes.append(expectEqual("board counts: a folder with no card has no entry",
                                counts[boardFolder("c")] ?? .empty, RepoCount.empty))
    outcomes.append(expectEqual("board counts: a folder with nothing reads as empty",
                                counts[boardFolder("none")] ?? .empty, RepoCount.empty))
    outcomes.append(expectEqual("board counts: a folder with a backlog entry only counts it",
                                BoardCounts.perRepo(tasks: [], backlog: [boardFolder("d"): [sidebarEntry("D1")]])[boardFolder("d")],
                                RepoCount(todo: 1, working: 0, review: 0)))
    outcomes.append(expectEqual("board counts: the review flag is per folder",
                                counts[boardFolder("b")]?.needsReview, false))
    outcomes.append(expectEqual("board counts: the review flag follows the To be merged count",
                                counts[boardFolder("a")]?.needsReview, true))
    let reviewOnly = BoardCounts.perRepo(
        tasks: [boardTask("r", repo: boardFolder("e"), title: "R", status: "review")], backlog: [:]
    )
    outcomes.append(expectEqual("board counts: a folder with a card in To be merged is flagged",
                                reviewOnly[boardFolder("e")], RepoCount(todo: 0, working: 0, review: 1)))
    outcomes.append(expectEqual("board counts: a Failed card is open, counted on its own",
                                BoardCounts.perRepo(tasks: [boardTask("x", repo: boardFolder("g"), status: "failed")], backlog: [:])[boardFolder("g")],
                                RepoCount(todo: 0, working: 0, review: 0, failed: 1)))
    outcomes.append(expectEqual("board counts: open includes Failed",
                                BoardCounts.perRepo(tasks: [boardTask("x", repo: boardFolder("g"), status: "failed"),
                                                            boardTask("y", repo: boardFolder("g"), status: "done")],
                                                    backlog: [:])[boardFolder("g")]?.open, 1))
    outcomes.append(expectEqual("board counts: no tasks and no backlog gives no counts",
                                BoardCounts.perRepo(tasks: [], backlog: [:]), [:]))
    return outcomes
}
