import Foundation

/// The open cards of one repo, as the board's sidebar shows them.
public struct RepoCount: Equatable, Sendable {
    /// The cards in To-do (stored and backlog), Working and To be merged. Done is not counted.
    public let open: Int
    /// True while a card of the repo is in To be merged.
    public let needsReview: Bool

    public init(open: Int, needsReview: Bool) {
        self.open = open
        self.needsReview = needsReview
    }

    /// A repo with no open card.
    public static let empty = RepoCount(open: 0, needsReview: false)
}

/// The sidebar's totals. Pure: derived from the stored tasks and the backlog entries, and never from a
/// filter, so the sidebar always shows every repo's totals.
public enum BoardCounts {
    /// The open cards per repo id, counted from the columns `BoardColumns.build` gives (so a started
    /// backlog entry counts once, as its task). A repo with no open card is absent; read it as `.empty`.
    public static func perRepo(tasks: [TaskCard], backlog: [String: [BacklogEntry]]) -> [String: RepoCount] {
        let columns = BoardColumns.build(tasks: tasks, backlog: backlog)
        var open: [String: Int] = [:]
        for item in columns.todo + columns.working + columns.review {
            open[item.repoID, default: 0] += 1
        }
        let review = Set(columns.review.map(\.repoID))
        var counts: [String: RepoCount] = [:]
        for (repoID, count) in open {
            counts[repoID] = RepoCount(open: count, needsReview: review.contains(repoID))
        }
        return counts
    }

    /// The totals of every repo: the sum of the open cards, and whether any repo needs review.
    public static func total(_ counts: [String: RepoCount]) -> RepoCount {
        RepoCount(
            open: counts.values.reduce(0) { $0 + $1.open },
            needsReview: counts.values.contains { $0.needsReview }
        )
    }
}
