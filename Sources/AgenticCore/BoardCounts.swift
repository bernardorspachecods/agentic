import Foundation

public struct RepoCount: Equatable, Sendable {
    public let todo: Int
    public let working: Int
    public let toMerge: Int

    public init(todo: Int, working: Int, toMerge: Int = 0) {
        self.todo = todo
        self.working = working
        self.toMerge = toMerge
    }

    public var open: Int {
        todo + working + toMerge
    }

    func count(in column: BoardColumnKind) -> Int {
        switch column {
        case .todo: todo
        case .working: working
        case .toMerge: toMerge
        }
    }

    public static let empty = RepoCount(todo: 0, working: 0, toMerge: 0)
}

public enum BoardCounts {
    public static func perRepo(tasks: [BkfTask], backlog: [String: [BacklogEntry]]) -> [String: RepoCount] {
        perRepo(columns: BoardColumns.build(tasks: tasks, backlog: backlog))
    }

    public static func perRepo(columns: BoardColumns) -> [String: RepoCount] {
        let todo = countByFolder(columns.todo)
        let working = countByFolder(columns.working)
        let toMerge = countByFolder(columns.toMerge)
        let folders = Set(todo.keys).union(working.keys).union(toMerge.keys)
        return Dictionary(uniqueKeysWithValues: folders.map { folder in
            (folder, RepoCount(todo: todo[folder, default: 0],
                               working: working[folder, default: 0],
                               toMerge: toMerge[folder, default: 0]))
        })
    }

    private static func countByFolder(_ items: [BoardItem]) -> [String: Int] {
        var counts: [String: Int] = [:]
        for item in items {
            counts[Repo.canonicalPath(item.repoPath), default: 0] += 1
        }
        return counts
    }
}
