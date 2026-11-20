import Foundation

/// The cards of one repo, as the board's sidebar shows them, per column.
public struct RepoCount: Equatable, Sendable {
    /// The cards in To-do (stored and backlog).
    public let todo: Int
    /// The cards in Working.
    public let working: Int
    /// The cards in Needs you.
    public let needsYou: Int
    /// The cards in To be merged.
    public let toMerge: Int

    public init(todo: Int, working: Int, needsYou: Int, toMerge: Int = 0) {
        self.todo = todo
        self.working = working
        self.needsYou = needsYou
        self.toMerge = toMerge
    }

    /// The open cards: every column, since each one still holds unfinished work.
    public var open: Int {
        todo + working + needsYou + toMerge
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
        case .toMerge: toMerge
        }
    }

    /// A repo with no card in any column.
    public static let empty = RepoCount(todo: 0, working: 0, needsYou: 0, toMerge: 0)
}

/// The sidebar's totals, derived from the board the caller passes in.
public enum BoardCounts {
    /// Counts cards from a listing and its backlog.
    public static func perRepo(tasks: [BkfTask], backlog: [String: [BacklogEntry]]) -> [String: RepoCount] {
        perRepo(columns: BoardColumns.build(tasks: tasks, backlog: backlog))
    }

    /// Counts every card in the given columns by canonical repo path. A folder with no card is absent.
    public static func perRepo(columns: BoardColumns) -> [String: RepoCount] {
        let todo = countByFolder(columns.todo)
        let working = countByFolder(columns.working)
        let needsYou = countByFolder(columns.needsYou)
        let toMerge = countByFolder(columns.toMerge)
        let folders = Set(todo.keys).union(working.keys).union(needsYou.keys).union(toMerge.keys)
        return Dictionary(uniqueKeysWithValues: folders.map { folder in
            (folder, RepoCount(todo: todo[folder, default: 0],
                               working: working[folder, default: 0],
                               needsYou: needsYou[folder, default: 0],
                               toMerge: toMerge[folder, default: 0]))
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
