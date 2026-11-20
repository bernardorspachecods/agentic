import Foundation

/// One card of the board: a stored task, or a backlog entry of a repo that has not been started.
public enum BoardItem: Equatable, Sendable, Identifiable {
    case task(TaskCard)
    case backlog(repoID: String, entry: BacklogEntry)

    /// The task id for a task; the repo id and the entry key for a backlog entry (a repo id cannot hold a line break).
    public var id: String {
        switch self {
        case .task(let card): return card.id
        case .backlog(let repoID, let entry): return repoID + "\n" + entry.key
        }
    }

    /// The repo the card belongs to.
    public var repoID: String {
        switch self {
        case .task(let card): return card.repoID
        case .backlog(let repoID, _): return repoID
        }
    }

    /// The card's title: the task's title, or the backlog entry's heading.
    public var title: String {
        switch self {
        case .task(let card): return card.title
        case .backlog(_, let entry): return entry.heading
        }
    }

    /// The card's body: the task's body, or the backlog entry's body.
    public var body: String {
        switch self {
        case .task(let card): return card.body
        case .backlog(_, let entry): return entry.body
        }
    }
}

/// The four columns of the board. Pure: it derives the columns from the tasks and the backlog entries given.
public struct BoardColumns: Equatable, Sendable {
    public var todo: [BoardItem]
    public var working: [BoardItem]
    public var review: [BoardItem]
    public var done: [BoardItem]

    public init(todo: [BoardItem], working: [BoardItem], review: [BoardItem], done: [BoardItem]) {
        self.todo = todo
        self.working = working
        self.review = review
        self.done = done
    }

    /// The same columns, each keeping only the cards whose title or body contains every word of `query`
    /// (`NoteRules.matches`). A blank query keeps every card.
    public func filtered(matching query: String) -> BoardColumns {
        func keep(_ items: [BoardItem]) -> [BoardItem] {
            items.filter { NoteRules.matches(query, text: $0.title + "\n" + $0.body) }
        }
        return BoardColumns(todo: keep(todo), working: keep(working), review: keep(review), done: keep(done))
    }

    /// The columns. Each task goes to the column of its status. `todo` lists the todo tasks first, then the
    /// backlog entries of each repo (repo ids sorted, entries in file order), without any entry whose key is
    /// the `source` of a task of the same repo in any status. `done` is newest first; the others keep the order given.
    public static func build(tasks: [TaskCard], backlog: [String: [BacklogEntry]]) -> BoardColumns {
        let started = Set(tasks.compactMap { task in task.source.map { StartedKey(repoID: task.repoID, source: $0) } })
        var todo = tasks.filter { $0.status == .todo }.map(BoardItem.task)
        for repoID in backlog.keys.sorted() {
            for entry in backlog[repoID] ?? [] where !started.contains(StartedKey(repoID: repoID, source: entry.key)) {
                todo.append(.backlog(repoID: repoID, entry: entry))
            }
        }
        return BoardColumns(
            todo: todo,
            working: tasks.filter { $0.status == .working }.map(BoardItem.task),
            review: tasks.filter { $0.status == .review }.map(BoardItem.task),
            done: newestFirst(tasks.filter { $0.status == .done })
        )
    }

    /// Sorted by `updated`, newest first; equal times keep the order given.
    private static func newestFirst(_ tasks: [TaskCard]) -> [BoardItem] {
        tasks.enumerated()
            .sorted { first, second in
                first.element.updated != second.element.updated
                    ? first.element.updated > second.element.updated
                    : first.offset < second.offset
            }
            .map { BoardItem.task($0.element) }
    }
}

/// A task's source names a backlog entry of the same repo.
private struct StartedKey: Hashable {
    let repoID: String
    let source: String
}
