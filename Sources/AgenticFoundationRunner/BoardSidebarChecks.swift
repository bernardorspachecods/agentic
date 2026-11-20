import Foundation
import AgenticCore

/// The ids of the cards in a set of columns, in column order; a backlog card is named by its heading.
private func cardNames(_ columns: BoardColumns) -> [String] {
    boardItemNames(columns.todo + columns.working + columns.needsYou + columns.toMerge)
}

/// The board's card search (`BoardColumns.filtered`) and the sidebar's counts (`BoardCounts`, keyed by folder).
func boardSidebarChecks() -> [Outcome] {
    boardSearchChecks() + boardCountChecks()
}

private func boardSearchChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    let columns = BoardColumns.build(
        tasks: [
            boardTask("title-hit", title: "Fix the Login page", status: "todo"),
            boardTask("body-hit", title: "Unrelated", body: "The cache is stale", status: "working"),
            boardTask("both-words-split", title: "Alpha", body: "beta gamma", status: "review"),
            boardTask("failed-hit", title: "Broke on login", status: "failed"),
            boardTask("miss", title: "Nothing here", body: "plain", status: "to-merge"),
            boardTask("merge-hit", title: "Archived task", status: "to-merge"),
        ],
        backlog: [boardFolder("a"): [boardEntry("Backlog login", body: "a CACHE entry")]]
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
    let mergeSearch = columns.filtered(matching: "plain")
    outcomes.append(expectEqual("board search: all lists are filtered",
                                cardNames(mergeSearch), ["miss"]))
    outcomes.append(expect("board search: the filter leaves the other columns empty",
                           mergeSearch.todo.isEmpty && mergeSearch.working.isEmpty && mergeSearch.needsYou.isEmpty))
    outcomes.append(expectEqual("board search: a matching card in To be merged stays in To be merged",
                                boardItemNames(columns.filtered(matching: "archived").toMerge), ["merge-hit"]))
    return outcomes
}

private func boardCountChecks() -> [Outcome] {
    func countsFor(_ tasks: [BkfTask], backlog: [String: [BacklogEntry]] = [:]) -> [String: RepoCount] {
        BoardCounts.perRepo(columns: BoardColumns.build(tasks: tasks, backlog: backlog))
    }

    var outcomes = [Outcome]()
    let tasks = [
        boardTask("started", repo: boardFolder("a"), title: "Started", status: "working", source: "backlog:backlog.md#A1"),
        boardTask("todo-b", repo: boardFolder("b"), title: "B task", status: "todo"),
        boardTask("review-a", repo: boardFolder("a"), title: "A review", status: "review"),
        boardTask("failed-a", repo: boardFolder("a"), status: "failed"),
        boardTask("attended-a", repo: boardFolder("a"), status: "working", attention: boardAttention),
        boardTask("merge-a", repo: boardFolder("a"), title: "A merge", status: "to-merge"),
        boardTask("merge-failed-e", repo: boardFolder("e"), status: "to-merge", attention: boardMergeFailed),
        boardTask("done-a", repo: boardFolder("a"), title: "A done", status: "done"),
        boardTask("done-b", repo: boardFolder("b"), title: "B done", status: "done"),
        boardTask("folded-a", repo: boardFolder("a"), status: "working", kind: "unit", parent: "started"),
        boardTask("folded-only", repo: boardFolder("folded"), status: "failed", kind: "unit", parent: "started"),
    ]
    let backlog = [boardFolder("a"): [boardEntry("A1"), boardEntry("A2")], boardFolder("c"): []]
    let counts = countsFor(tasks, backlog: backlog)
    outcomes.append(expectEqual("board counts: totals agree between a listing and its derived columns",
                                BoardCounts.perRepo(tasks: tasks, backlog: backlog), counts))
    outcomes.append(expectEqual("board counts: each column is counted per folder, excluding folded units and legacy done",
                                counts[boardFolder("a")], RepoCount(todo: 1, working: 1, needsYou: 3, toMerge: 1)))
    outcomes.append(expectEqual("board counts: open cards are To-do, Working, Needs you and To be merged per folder",
                                counts[boardFolder("a")]?.open, 6))
    outcomes.append(expectEqual("board counts: a started backlog entry counts once, as its task",
                                counts[boardFolder("a")]?.todo, 1))
    outcomes.append(expectEqual("board counts: a backlog entry not started counts in To-do",
                                countsFor([], backlog: [boardFolder("f"): [boardEntry("F1"), boardEntry("F2")]])[boardFolder("f")],
                                RepoCount(todo: 2, working: 0, needsYou: 0)))
    outcomes.append(expectEqual("board counts: a legacy done task counts nowhere",
                                counts[boardFolder("b")], RepoCount(todo: 1, working: 0, needsYou: 0)))
    outcomes.append(expectEqual("board counts: a folder with only legacy done tasks has no entry",
                                countsFor([boardTask("only-done", repo: boardFolder("g"), status: "done")])[boardFolder("g")],
                                nil))
    outcomes.append(expectEqual("board counts: a folder with no card has no entry",
                                counts[boardFolder("c")], nil))
    outcomes.append(expectEqual("board counts: a folder with only folded units has no entry",
                                counts[boardFolder("folded")], nil))
    outcomes.append(expectEqual("board counts: a folder with nothing reads as empty",
                                counts[boardFolder("none")] ?? .empty, RepoCount.empty))
    outcomes.append(expectEqual("board counts: a folder with a backlog entry only counts it",
                                countsFor([], backlog: [boardFolder("d"): [boardEntry("D1")]])[boardFolder("d")],
                                RepoCount(todo: 1, working: 0, needsYou: 0)))
    outcomes.append(expectEqual("board counts: the attention flag is per folder",
                                counts[boardFolder("b")]?.needsAttention, false))
    outcomes.append(expectEqual("board counts: the attention flag follows the Needs you count",
                                counts[boardFolder("a")]?.needsAttention, true))
    outcomes.append(expectEqual("board counts: a merge that failed counts in Needs you, so it sets the attention flag",
                                counts[boardFolder("e")], RepoCount(todo: 0, working: 0, needsYou: 1, toMerge: 0)))
    let reviewOnly = countsFor([boardTask("r", status: "review")])[boardFolder("a")]
    outcomes.append(expectEqual("board counts: a legacy review task counts in Needs you",
                                reviewOnly, RepoCount(todo: 0, working: 0, needsYou: 1)))
    let failed = boardTask("x", status: "failed")
    let failedOnly = countsFor([failed])[boardFolder("a")]
    outcomes.append(expectEqual("board counts: a failed task counts in Needs you",
                                failedOnly, RepoCount(todo: 0, working: 0, needsYou: 1)))
    outcomes.append(expectEqual("board counts: a failed task alone sets the attention flag",
                                failedOnly?.needsAttention, true))
    outcomes.append(expectEqual("board counts: open includes failed tasks and excludes legacy done",
                                countsFor([failed, boardTask("y", status: "done")])[boardFolder("a")]?.open, 1))
    outcomes.append(expectEqual("board counts: a to-merge task alone counts in To be merged, and is open",
                                countsFor([boardTask("m", status: "to-merge")])[boardFolder("a")],
                                RepoCount(todo: 0, working: 0, needsYou: 0, toMerge: 1)))
    outcomes.append(expectEqual("board counts: no tasks and no backlog gives no counts",
                                countsFor([]), [:]))
    return outcomes
}
