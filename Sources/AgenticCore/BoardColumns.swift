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
    case needsYou
    case done
}

/// The four columns of the board, with older Done cards kept separately.
public struct BoardColumns: Equatable, Sendable {
    public var todo: [BoardItem]
    public var working: [BoardItem]
    public var needsYou: [BoardItem]
    public var done: [BoardItem]
    public var doneOlder: [BoardItem]

    public init(todo: [BoardItem], working: [BoardItem], needsYou: [BoardItem], done: [BoardItem], doneOlder: [BoardItem]) {
        self.todo = todo
        self.working = working
        self.needsYou = needsYou
        self.done = done
        self.doneOlder = doneOlder
    }

    /// The cards shown in a column.
    public func items(in column: BoardColumnKind) -> [BoardItem] {
        switch column {
        case .todo: todo
        case .working: working
        case .needsYou: needsYou
        case .done: done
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
        BoardColumns(
            todo: todo.filter(include), working: working.filter(include), needsYou: needsYou.filter(include),
            done: done.filter(include), doneOlder: doneOlder.filter(include)
        )
    }

    /// Derives cards from the full listing. Units with a listed parent fold into it. To-do lists tasks
    /// first and then unstarted backlog entries by canonical folder path and file order. Open tasks
    /// keep listing order. Done is split at 24 hours, with each list newest first.
    public static func build(tasks: [BkfTask], backlog: [String: [BacklogEntry]], now: Date) -> BoardColumns {
        let taskIDs = Set(tasks.map(\.id))
        var columns = BoardColumns(todo: [], working: [], needsYou: [], done: [], doneOlder: [])
        var doneTasks: [BkfTask] = []
        for task in tasks {
            if task.kind == .unit, let parent = task.parent, taskIDs.contains(parent) { continue }
            switch task.status {
            case .todo: columns.todo.append(.task(task))
            case .working where task.attention == nil: columns.working.append(.task(task))
            case .working, .review, .failed: columns.needsYou.append(.task(task))
            case .done: doneTasks.append(task)
            }
        }
        columns.todo += unstartedBacklog(tasks: tasks, backlog: backlog)
        (columns.done, columns.doneOlder) = splitDone(doneTasks, now: now)
        return columns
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

    /// Equal dates keep listing order. Unparseable dates go last in the older list.
    private static func splitDone(_ tasks: [BkfTask], now: Date) -> (recent: [BoardItem], older: [BoardItem]) {
        let formatter = ISO8601DateFormatter()
        let recentRange = now.addingTimeInterval(-24 * 60 * 60)...now
        let sorted = tasks.map { (task: $0, updated: formatter.date(from: $0.updated)) }
            .sorted { first, second in
                guard let firstDate = first.updated else { return false }
                guard let secondDate = second.updated else { return true }
                return firstDate > secondDate
            }
        var recent: [BoardItem] = []
        var older: [BoardItem] = []
        for (task, updated) in sorted {
            if let updated, recentRange.contains(updated) {
                recent.append(.task(task))
            } else {
                older.append(.task(task))
            }
        }
        return (recent, older)
    }
}

/// A task's source names a backlog entry of the same folder.
private struct StartedKey: Hashable {
    let folder: String
    let source: String
}
