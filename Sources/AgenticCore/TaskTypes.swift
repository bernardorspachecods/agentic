import Foundation

/// The column of a task. `review` is the "To be merged" column.
public enum TaskStatus: String, CaseIterable, Equatable, Sendable {
    case todo
    case working
    case review
    case done
}

/// One task: a value read from or written to its Markdown file. `id` and `created` are fixed when the
/// task is made, so no change to a task can alter them.
public struct TaskCard: Equatable, Sendable, Identifiable {
    public let id: String
    public var repoID: String
    public var title: String
    public var status: TaskStatus
    public var source: String?
    public var body: String
    public var implementer: String?
    public var model: String?
    public var effort: String?
    public var reviewer: String?
    public var worktree: String?
    public var branch: String?
    public var head: String?
    public var tmuxWindow: String?
    public var readyNote: String?
    public let created: Date
    public var updated: Date

    public init(
        id: String, repoID: String, title: String, status: TaskStatus,
        source: String? = nil, body: String = "",
        implementer: String? = nil, model: String? = nil, effort: String? = nil, reviewer: String? = nil,
        worktree: String? = nil, branch: String? = nil, head: String? = nil,
        tmuxWindow: String? = nil, readyNote: String? = nil,
        created: Date, updated: Date
    ) {
        self.id = id
        self.repoID = repoID
        self.title = title
        self.status = status
        self.source = source
        self.body = body
        self.implementer = implementer
        self.model = model
        self.effort = effort
        self.reviewer = reviewer
        self.worktree = worktree
        self.branch = branch
        self.head = head
        self.tmuxWindow = tmuxWindow
        self.readyNote = readyNote
        self.created = created
        self.updated = updated
    }
}

/// The typed errors of the task store and of the transitions. A thrown error writes nothing.
public enum TaskError: Error, Equatable, Sendable {
    /// The id is not `[a-z0-9-]{1,64}`. Nothing was read or written.
    case invalidID(String)
    /// No task file has this id.
    case unknownTask(String)
    /// The task file (named by its file name) exists but cannot be read as a task. It is left as it was.
    case corruptFile(String)
    /// The title is empty or only whitespace.
    case blankTitle
    /// The repo id is empty or has a line break.
    case invalidRepo(String)
    /// The status does not allow the transition.
    case invalidTransition(from: TaskStatus, to: TaskStatus)
    /// No free id was found for the time given.
    case idUnavailable
}

/// The tasks of a folder: the readable ones, sorted by `created` then `id`, and the names of the
/// task files that could not be read.
public struct TaskList: Equatable, Sendable {
    public var tasks: [TaskCard]
    public var unreadable: [String]

    public init(tasks: [TaskCard], unreadable: [String]) {
        self.tasks = tasks
        self.unreadable = unreadable
    }
}
