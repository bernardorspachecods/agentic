import Foundation

public enum BoardItem: Equatable, Sendable, Identifiable {
    case task(BkfTask)
    case backlog(repoPath: String, entry: BacklogEntry)

    public var id: String {
        switch self {
        case .task(let task): return task.id
        case .backlog(let path, let entry): return path + "\n" + entry.key
        }
    }

    public var repoPath: String {
        switch self {
        case .task(let task): return task.repo
        case .backlog(let path, _): return path
        }
    }

    public var title: String {
        switch self {
        case .task(let task): return task.title
        case .backlog(_, let entry): return entry.heading
        }
    }

    public var body: String {
        switch self {
        case .task(let task): return task.body
        case .backlog(_, let entry): return entry.body
        }
    }
}

public enum BoardColumnKind: String, CaseIterable, Sendable {
    case todo
    case working
    case toMerge
}

public struct BoardColumns: Equatable, Sendable {
    public var todo: [BoardItem]
    public var working: [BoardItem]
    public var toMerge: [BoardItem]

    public init(todo: [BoardItem], working: [BoardItem], toMerge: [BoardItem]) {
        self.todo = todo
        self.working = working
        self.toMerge = toMerge
    }

    public func items(in column: BoardColumnKind) -> [BoardItem] {
        switch column {
        case .todo: todo
        case .working: working
        case .toMerge: toMerge
        }
    }

    public func filtered(matching query: String) -> BoardColumns {
        filtering { NoteRules.matches(query, text: $0.title + "\n" + $0.body) }
    }

    public func filtered(forRepoID repoID: String, in repos: [Repo]) -> BoardColumns {
        filtering { BoardRepoPath.repoID(for: $0.repoPath, in: repos) == repoID }
    }

    private func filtering(_ include: (BoardItem) -> Bool) -> BoardColumns {
        BoardColumns(todo: todo.filter(include), working: working.filter(include), toMerge: toMerge.filter(include))
    }

    public static func build(tasks: [BkfTask], backlog: [String: [BacklogEntry]]) -> BoardColumns {
        let taskIDs = Set(tasks.map(\.id))
        var columns = BoardColumns(todo: [], working: [], toMerge: [])
        for task in tasks {
            if task.kind == .unit, let parent = task.parent, taskIDs.contains(parent) { continue }
            switch column(for: task) {
            case .todo?: columns.todo.append(.task(task))
            case .working?: columns.working.append(.task(task))
            case .toMerge?: columns.toMerge.append(.task(task))
            case nil: break
            }
        }
        columns.todo += unstartedBacklog(tasks: tasks, backlog: backlog)
        return columns
    }

    public static func column(for task: BkfTask) -> BoardColumnKind? {
        switch task.status {
        case .todo: .todo
        case .working, .review: .working
        case .toMerge: .toMerge
        case .failed, .done, .ended: nil
        }
    }

    private static func unstartedBacklog(tasks: [BkfTask], backlog: [String: [BacklogEntry]]) -> [BoardItem] {
        let started = Set(tasks.compactMap { task in
            task.source.map { StartedKey(folder: Repo.canonicalPath(task.repo), source: $0) }
        })
        let folders = Dictionary(backlog.map { (Repo.canonicalPath($0.key), $0.value) }, uniquingKeysWith: +)
        var items: [BoardItem] = []
        for folder in folders.keys.sorted() {
            for entry in folders[folder] ?? [] where !started.contains(StartedKey(folder: folder, source: entry.key)) {
                items.append(.backlog(repoPath: folder, entry: entry))
            }
        }
        return items
    }
}

private struct StartedKey: Hashable {
    let folder: String
    let source: String
}
