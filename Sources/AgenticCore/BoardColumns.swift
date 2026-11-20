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

/// The five columns of the board. Pure: it derives the columns from the tasks and the backlog entries given.
public struct BoardColumns: Equatable, Sendable {
    public var todo: [BoardItem]
    public var working: [BoardItem]
    public var review: [BoardItem]
    public var failed: [BoardItem]
    public var done: [BoardItem]

    public init(todo: [BoardItem], working: [BoardItem], review: [BoardItem], failed: [BoardItem], done: [BoardItem]) {
        self.todo = todo
        self.working = working
        self.review = review
        self.failed = failed
        self.done = done
    }

    /// The same columns, each keeping only the cards whose title or body contains every word of `query`
    /// (`NoteRules.matches`). A blank query keeps every card.
    public func filtered(matching query: String) -> BoardColumns {
        func keep(_ items: [BoardItem]) -> [BoardItem] {
            items.filter { NoteRules.matches(query, text: $0.title + "\n" + $0.body) }
        }
        return BoardColumns(
            todo: keep(todo), working: keep(working), review: keep(review), failed: keep(failed), done: keep(done)
        )
    }

    /// The columns. Each task goes to the column of its status. `todo` lists the todo tasks first, then the
    /// backlog entries of each folder (folders sorted by path, entries in file order), without any entry whose
    /// key is the `source` of a task of the same folder in any status. `done` is newest first; the others
    /// keep the order given. Folders are compared by `Repo.canonicalPath`, so a task and a backlog of the
    /// same folder match whatever spelling of the path each one carries.
    public static func build(tasks: [BkfTask], backlog: [String: [BacklogEntry]]) -> BoardColumns {
        let started = Set(tasks.compactMap { task in
            task.source.map { StartedKey(folder: Repo.canonicalPath(task.repo), source: $0) }
        })
        let folders = Dictionary(backlog.map { (Repo.canonicalPath($0.key), $0.value) }, uniquingKeysWith: +)
        var todo = tasks.filter { $0.status == .todo }.map(BoardItem.task)
        for folder in folders.keys.sorted() {
            for entry in folders[folder] ?? [] where !started.contains(StartedKey(folder: folder, source: entry.key)) {
                todo.append(.backlog(repoPath: folder, entry: entry))
            }
        }
        return BoardColumns(
            todo: todo,
            working: tasks.filter { $0.status == .working }.map(BoardItem.task),
            review: tasks.filter { $0.status == .review }.map(BoardItem.task),
            failed: tasks.filter { $0.status == .failed }.map(BoardItem.task),
            done: newestFirst(tasks.filter { $0.status == .done })
        )
    }

    /// Sorted by `updated`, newest first; equal times keep the order given. The times are UTC text in
    /// one format, so their text order is their time order.
    private static func newestFirst(_ tasks: [BkfTask]) -> [BoardItem] {
        tasks.enumerated()
            .sorted { first, second in
                first.element.updated != second.element.updated
                    ? first.element.updated > second.element.updated
                    : first.offset < second.offset
            }
            .map { BoardItem.task($0.element) }
    }
}

/// A task's source names a backlog entry of the same folder.
private struct StartedKey: Hashable {
    let folder: String
    let source: String
}
