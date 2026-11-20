import Foundation
import AgenticCore

private func sidebarTask(_ id: String, repo: String = "repo-a", title: String, body: String = "",
                         status: TaskStatus, source: String? = nil) -> TaskCard {
    TaskCard(id: id, repoID: repo, title: title, status: status, source: source, body: body,
             created: Date(timeIntervalSince1970: 0), updated: Date(timeIntervalSince1970: 0))
}

private func sidebarEntry(_ heading: String, body: String = "", file: String = "backlog.md") -> BacklogEntry {
    BacklogEntry(file: file, heading: heading, body: body, key: "backlog:\(file)#\(heading)")
}

/// The ids of the cards in a set of columns, in column order; a backlog card is named by its heading.
private func cardNames(_ columns: BoardColumns) -> [String] {
    (columns.todo + columns.working + columns.review + columns.done).map { item in
        switch item {
        case .task(let card): return card.id
        case .backlog(_, let entry): return "entry:" + entry.heading
        }
    }
}

/// The board's card search (`BoardColumns.filtered`) and the sidebar's counts (`BoardCounts`).
func boardSidebarChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    let columns = BoardColumns.build(
        tasks: [
            sidebarTask("title-hit", title: "Fix the Login page", status: .todo),
            sidebarTask("body-hit", title: "Unrelated", body: "The cache is stale", status: .working),
            sidebarTask("both-words-split", title: "Alpha", body: "beta gamma", status: .review),
            sidebarTask("miss", title: "Nothing here", body: "plain", status: .done),
        ],
        backlog: ["repo-a": [sidebarEntry("Backlog login", body: "a CACHE entry")]]
    )

    outcomes.append(expectEqual("board search: a blank query keeps every card",
                                cardNames(columns.filtered(matching: "")), cardNames(columns)))
    outcomes.append(expectEqual("board search: a whitespace-only query keeps every card",
                                cardNames(columns.filtered(matching: "  \t ")), cardNames(columns)))
    outcomes.append(expectEqual("board search: a word found in the title matches",
                                cardNames(columns.filtered(matching: "login")),
                                ["title-hit", "entry:Backlog login"]))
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
                                ["title-hit", "entry:Backlog login"]))
    outcomes.append(expectEqual("board search: accents are ignored",
                                cardNames(BoardColumns.build(
                                    tasks: [sidebarTask("cafe", title: "Café menu", status: .todo)],
                                    backlog: [:]).filtered(matching: "cafe")), ["cafe"]))
    outcomes.append(expectEqual("board search: accents in the query match plain text",
                                cardNames(BoardColumns.build(
                                    tasks: [sidebarTask("plain", title: "cafe menu", status: .todo)],
                                    backlog: [:]).filtered(matching: "café")), ["plain"]))
    outcomes.append(expectEqual("board search: a backlog entry matches on its body",
                                cardNames(columns.filtered(matching: "cache")),
                                ["entry:Backlog login", "body-hit"]))
    let doneSearch = columns.filtered(matching: "plain")
    outcomes.append(expectEqual("board search: all four columns are filtered",
                                cardNames(doneSearch), ["miss"]))
    outcomes.append(expect("board search: the filter leaves the other columns empty",
                           doneSearch.todo.isEmpty && doneSearch.working.isEmpty && doneSearch.review.isEmpty))

    let started = [
        sidebarTask("started", repo: "repo-a", title: "Started", status: .working, source: "backlog:backlog.md#A1"),
        sidebarTask("todo-b", repo: "repo-b", title: "B task", status: .todo),
        sidebarTask("review-a", repo: "repo-a", title: "A review", status: .review),
        sidebarTask("done-a", repo: "repo-a", title: "A done", status: .done),
        sidebarTask("done-b", repo: "repo-b", title: "B done", status: .done),
    ]
    let counts = BoardCounts.perRepo(
        tasks: started,
        backlog: ["repo-a": [sidebarEntry("A1"), sidebarEntry("A2")], "repo-c": []]
    )
    outcomes.append(expectEqual("board counts: each column is counted per repo",
                                counts["repo-a"], RepoCount(todo: 1, working: 1, review: 1)))
    outcomes.append(expectEqual("board counts: open cards are To-do, Working and To be merged per repo",
                                counts["repo-a"]?.open, 3))
    outcomes.append(expectEqual("board counts: a started backlog entry counts once, as its task",
                                counts["repo-a"]?.todo, 1))
    outcomes.append(expectEqual("board counts: a backlog entry not started counts in To-do",
                                BoardCounts.perRepo(tasks: [], backlog: ["repo-f": [sidebarEntry("F1"), sidebarEntry("F2")]])["repo-f"],
                                RepoCount(todo: 2, working: 0, review: 0)))
    outcomes.append(expectEqual("board counts: Done is not counted",
                                counts["repo-b"], RepoCount(todo: 1, working: 0, review: 0)))
    outcomes.append(expectEqual("board counts: a repo with only Done cards has no entry",
                                counts["repo-c"] ?? .empty, RepoCount.empty))
    outcomes.append(expectEqual("board counts: a repo with nothing reads as empty",
                                counts["no-such-repo"] ?? .empty, RepoCount.empty))
    outcomes.append(expectEqual("board counts: a repo with a backlog entry only counts it",
                                BoardCounts.perRepo(tasks: [], backlog: ["repo-d": [sidebarEntry("D1")]])["repo-d"],
                                RepoCount(todo: 1, working: 0, review: 0)))
    outcomes.append(expectEqual("board counts: the review flag is per repo",
                                counts["repo-b"]?.needsReview, false))
    outcomes.append(expectEqual("board counts: the review flag follows the To be merged count",
                                counts["repo-a"]?.needsReview, true))
    let reviewOnly = BoardCounts.perRepo(
        tasks: [sidebarTask("r", repo: "repo-e", title: "R", status: .review)], backlog: [:]
    )
    outcomes.append(expectEqual("board counts: a repo with a card in To be merged is flagged",
                                reviewOnly["repo-e"], RepoCount(todo: 0, working: 0, review: 1)))
    outcomes.append(expectEqual("board counts: no tasks and no backlog gives no counts",
                                BoardCounts.perRepo(tasks: [], backlog: [:]), [:]))
    outcomes.append(expectEqual("board counts: the total sums each column over every repo",
                                BoardCounts.total(counts), RepoCount(todo: 2, working: 1, review: 1)))
    outcomes.append(expectEqual("board counts: the total open count is the sum of the open cards",
                                BoardCounts.total(counts).open, 4))
    outcomes.append(expectEqual("board counts: the total keeps the review flag",
                                BoardCounts.total(counts).needsReview, true))
    outcomes.append(expectEqual("board counts: the total of nothing is empty",
                                BoardCounts.total([:]), RepoCount.empty))
    return outcomes
}
