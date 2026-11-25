import Foundation

/// One card of the board: a task `bkf` lists, or a backlog entry of a repo that has not been started.
public enum BoardItem: Equatable, Sendable, Identifiable {
    case task(BkfTask)
    /// `repoPath` is the repo's folder, as `Repo.canonicalPath` names it.
    case backlog(repoPath: String, entry: BacklogEntry)

    /// The task id for a task; the folder and the entry key for a backlog entry (a path cannot hold a line break).
    public var id: String {
        switch self {
        case .task(let task): return task.id
        case .backlog(let path, let entry): return path + "\n" + entry.key
        }
    }

    /// The folder the card belongs to: the task's repo, or the backlog's repo.
    public var repoPath: String {
        switch self {
        case .task(let task): return task.repo
        case .backlog(let path, _): return path
        }
    }

    /// The card's title: the task's title, or the backlog entry's heading.
    public var title: String {
        switch self {
        case .task(let task): return task.title
        case .backlog(_, let entry): return entry.heading
        }
    }

    /// The card's body: the task's body, or the backlog entry's body.
    public var body: String {
        switch self {
        case .task(let task): return task.body
        case .backlog(_, let entry): return entry.body
        }
    }
}

/// The columns of the board, in display order.
public enum BoardColumnKind: String, CaseIterable, Sendable {
    case todo
    case working
    case toMerge
}

/// The three columns of the board.
public struct BoardColumns: Equatable, Sendable {
    public var todo: [BoardItem]
    public var working: [BoardItem]
    public var toMerge: [BoardItem]

    public init(todo: [BoardItem], working: [BoardItem], toMerge: [BoardItem]) {
        self.todo = todo
        self.working = working
        self.toMerge = toMerge
    }

    /// The cards shown in a column.
    public func items(in column: BoardColumnKind) -> [BoardItem] {
        switch column {
        case .todo: todo
        case .working: working
        case .toMerge: toMerge
        }
    }

    /// The same columns, each keeping only the cards whose title or body contains every word of `query`
    /// (`NoteRules.matches`). A blank query keeps every card.
    public func filtered(matching query: String) -> BoardColumns {
        filtering { NoteRules.matches(query, text: $0.title + "\n" + $0.body) }
    }

    /// Scopes the derived board to one repo after units have been folded against the full listing.
    public func filtered(forRepoID repoID: String, in repos: [Repo]) -> BoardColumns {
        filtering { BoardRepoPath.repoID(for: $0.repoPath, in: repos) == repoID }
    }

    private func filtering(_ include: (BoardItem) -> Bool) -> BoardColumns {
        BoardColumns(todo: todo.filter(include), working: working.filter(include), toMerge: toMerge.filter(include))
    }

    /// Derives cards from the listing it is given. Units with a listed parent fold into it. To-do lists tasks
    /// first and then unstarted backlog entries by canonical folder path and file order. The other columns keep
    /// listing order. A task that `column(for:)` places nowhere (a failed or legacy done task) is not a card.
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

    /// The column a stored task belongs to, or nil when the board shows it nowhere. Attention does not move a
    /// card: a working task stays in Working, and a task in the merge queue stays in To be merged, even when its
    /// merge failed. Legacy `review` is in Working. Failed and legacy `done` tasks are in no column.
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

/// A task's source names a backlog entry of the same folder.
private struct StartedKey: Hashable {
    let folder: String
    let source: String
}
