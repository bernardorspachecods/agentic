import Foundation

/// The open cards of one repo, as the board's sidebar shows them, per column. Done is not counted.
public struct RepoCount: Equatable, Sendable {
    /// The cards in To-do (stored and backlog).
    public let todo: Int
    /// The cards in Working.
    public let working: Int
    /// The cards in To be merged.
    public let review: Int

    public init(todo: Int, working: Int, review: Int) {
        self.todo = todo
        self.working = working
        self.review = review
    }

    /// The open cards: To-do, Working and To be merged together.
    public var open: Int {
        todo + working + review
    }

    /// True while a card of the repo is in To be merged.
    public var needsReview: Bool {
        review > 0
    }

    /// A repo with no open card.
    public static let empty = RepoCount(todo: 0, working: 0, review: 0)
}

/// The sidebar's totals. Pure: derived from the stored tasks and the backlog entries, and never from a
/// filter, so the sidebar always shows every repo's totals.
public enum BoardCounts {
    /// The open cards per repo id, counted from the columns `BoardColumns.build` gives (so a started
    /// backlog entry counts once, as its task). A repo with no open card is absent; read it as `.empty`.
    public static func perRepo(tasks: [TaskCard], backlog: [String: [BacklogEntry]]) -> [String: RepoCount] {
        let columns = BoardColumns.build(tasks: tasks, backlog: backlog)
        let todo = countByRepo(columns.todo)
        let working = countByRepo(columns.working)
        let review = countByRepo(columns.review)
        let repoIDs = Set(todo.keys).union(working.keys).union(review.keys)
        return Dictionary(uniqueKeysWithValues: repoIDs.map { repoID in
            (repoID, RepoCount(todo: todo[repoID, default: 0],
                               working: working[repoID, default: 0],
                               review: review[repoID, default: 0]))
        })
    }

    /// The totals of every repo: each column summed over the repos.
    public static func total(_ counts: [String: RepoCount]) -> RepoCount {
        RepoCount(
            todo: counts.values.reduce(0) { $0 + $1.todo },
            working: counts.values.reduce(0) { $0 + $1.working },
            review: counts.values.reduce(0) { $0 + $1.review }
        )
    }

    /// How many items of a column belong to each repo.
    private static func countByRepo(_ items: [BoardItem]) -> [String: Int] {
        var counts: [String: Int] = [:]
        for item in items {
            counts[item.repoID, default: 0] += 1
        }
        return counts
    }
}
