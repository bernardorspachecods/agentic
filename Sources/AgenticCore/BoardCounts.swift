import Foundation

/// The cards of one repo, as the board's sidebar shows them, per column. `open` is the To-do, Working, To be merged and
/// Failed cards; Done is counted on its own and is not part of `open`.
public struct RepoCount: Equatable, Sendable {
    /// The cards in To-do (stored and backlog).
    public let todo: Int
    /// The cards in Working.
    public let working: Int
    /// The cards in To be merged.
    public let review: Int
    /// The cards in Failed: they wait for the owner's action, so they are open.
    public let failed: Int
    /// The cards in Done.
    public let done: Int

    public init(todo: Int, working: Int, review: Int, failed: Int = 0, done: Int = 0) {
        self.todo = todo
        self.working = working
        self.review = review
        self.failed = failed
        self.done = done
    }

    /// The open cards: To-do, Working, To be merged and Failed together.
    public var open: Int {
        todo + working + review + failed
    }

    /// True while a card of the repo is in To be merged.
    public var needsReview: Bool {
        review > 0
    }

    /// A repo with no card in any column.
    public static let empty = RepoCount(todo: 0, working: 0, review: 0, done: 0)
}

/// The sidebar's totals. Pure: derived from the tasks and the backlog entries, and never from a
/// filter, so the sidebar always shows every repo's totals.
public enum BoardCounts {
    /// The cards per folder (To-do, Working, To be merged, Failed, Done), keyed by `Repo.canonicalPath` of the folder,
    /// counted from the columns `BoardColumns.build` gives (so a started backlog entry counts once, as its task). A folder
    /// with no card is absent; read it as `.empty`.
    public static func perRepo(tasks: [BkfTask], backlog: [String: [BacklogEntry]]) -> [String: RepoCount] {
        let columns = BoardColumns.build(tasks: tasks, backlog: backlog)
        let todo = countByFolder(columns.todo)
        let working = countByFolder(columns.working)
        let review = countByFolder(columns.review)
        let failed = countByFolder(columns.failed)
        let done = countByFolder(columns.done)
        let folders = Set(todo.keys).union(working.keys).union(review.keys).union(failed.keys).union(done.keys)
        return Dictionary(uniqueKeysWithValues: folders.map { folder in
            (folder, RepoCount(todo: todo[folder, default: 0],
                               working: working[folder, default: 0],
                               review: review[folder, default: 0],
                               failed: failed[folder, default: 0],
                               done: done[folder, default: 0]))
        })
    }

    /// How many items of a column belong to each folder.
    private static func countByFolder(_ items: [BoardItem]) -> [String: Int] {
        var counts: [String: Int] = [:]
        for item in items {
            counts[Repo.canonicalPath(item.repoPath), default: 0] += 1
        }
        return counts
    }
}
