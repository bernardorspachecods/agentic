import Foundation

/// The cards of one repo, as the board's sidebar shows them, per column.
public struct RepoCount: Equatable, Sendable {
    /// The cards in To-do (stored and backlog).
    public let todo: Int
    /// The cards in Working.
    public let working: Int
    /// The cards in Needs you.
    public let needsYou: Int
    /// All Done cards, including older ones.
    public let done: Int

    public init(todo: Int, working: Int, needsYou: Int, done: Int = 0) {
        self.todo = todo
        self.working = working
        self.needsYou = needsYou
        self.done = done
    }

    /// The open cards: To-do, Working and Needs you together.
    public var open: Int {
        todo + working + needsYou
    }

    /// True while a card of the repo is in Needs you.
    public var needsAttention: Bool {
        needsYou > 0
    }

    func count(in column: BoardColumnKind) -> Int {
        switch column {
        case .todo: todo
        case .working: working
        case .needsYou: needsYou
        case .done: done
        }
    }

    /// A repo with no card in any column.
    public static let empty = RepoCount(todo: 0, working: 0, needsYou: 0, done: 0)
}

/// The sidebar's totals, derived from the unfiltered board.
public enum BoardCounts {
    /// Counts cards from a listing and its backlog. The age of a Done card has no effect on the totals.
    public static func perRepo(tasks: [BkfTask], backlog: [String: [BacklogEntry]]) -> [String: RepoCount] {
        perRepo(columns: BoardColumns.build(tasks: tasks, backlog: backlog, now: .distantPast))
    }

    /// Counts every card in the given columns by canonical repo path. A folder with no card is absent.
    public static func perRepo(columns: BoardColumns) -> [String: RepoCount] {
        let todo = countByFolder(columns.todo)
        let working = countByFolder(columns.working)
        let needsYou = countByFolder(columns.needsYou)
        let done = countByFolder(columns.done + columns.doneOlder)
        let folders = Set(todo.keys).union(working.keys).union(needsYou.keys).union(done.keys)
        return Dictionary(uniqueKeysWithValues: folders.map { folder in
            (folder, RepoCount(todo: todo[folder, default: 0],
                               working: working[folder, default: 0],
                               needsYou: needsYou[folder, default: 0],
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
