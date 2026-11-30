import Foundation

/// The agent CLI that does a task. The raw value is the command word.
public enum TaskImplementer: String, CaseIterable, Equatable, Sendable {
    case claude
    case codex

    /// The name the owner reads: "Claude" or "Codex".
    public var displayName: String {
        switch self {
        case .claude: "Claude"
        case .codex: "Codex"
        }
    }
}

/// What the session itself is: the implementer of the task, or the reviewer of work that another model does.
public enum SessionRole: String, CaseIterable, Equatable, Sendable {
    case implementer
    case reviewer

    /// The role of the other model in the pair.
    public var other: SessionRole {
        self == .implementer ? .reviewer : .implementer
    }
}

/// Why launch options are refused. One case per problem; nothing is started when one is thrown.
public enum TaskLaunchError: Error, Equatable, Sendable {
    /// The model is empty, longer than 40 characters, or has a character outside `A-Z a-z 0-9 . _ -`.
    case invalidModel(String)
    /// The effort has the same shape rule as the model.
    case invalidEffort(String)
}

/// One model in a task: its agent, model and effort. The model and the effort reach a shell command line,
/// so they are accepted only in a safe shape.
public struct RoleChoice: Equatable, Sendable {
    public let agent: TaskImplementer
    public let model: String
    public let effort: String

    /// The shape a model or an effort must have to reach a command line: 1 to 40 letters, digits, dots,
    /// underscores or hyphens. The one rule; every model and effort the app passes to `bkf` is checked with it.
    public static func isSafeShape(_ value: String) -> Bool {
        value.wholeMatch(of: /[A-Za-z0-9._-]{1,40}/) != nil
    }

    public init(agent: TaskImplementer, model: String, effort: String) throws {
        guard Self.isSafeShape(model) else {
            throw TaskLaunchError.invalidModel(model)
        }
        guard Self.isSafeShape(effort) else {
            throw TaskLaunchError.invalidEffort(effort)
        }
        self.agent = agent
        self.model = model
        self.effort = effort
    }

    /// The choice as the owner reads it, for example "Claude opus (high)".
    public var summary: String {
        "\(agent.displayName) \(model) (\(effort))"
    }
}

/// The options of one task launch. The session is the model that opens in the tmux window; the other
/// is the independent model of the pair, or nil when there is none and the session does both roles.
public struct TaskLaunchOptions: Equatable, Sendable {
    public let mode: TaskMode
    public let sessionRole: SessionRole
    public let session: RoleChoice
    public let other: RoleChoice?
    /// Remote Control on from the start of the session. Only Claude has it, so `launchesWithRemoteControl` is the truth.
    public let remoteControl: Bool

    public init(
        mode: TaskMode, sessionRole: SessionRole, session: RoleChoice, other: RoleChoice?, remoteControl: Bool = false
    ) {
        self.mode = mode
        self.sessionRole = sessionRole
        self.session = session
        self.other = other
        self.remoteControl = remoteControl
    }

    /// What `bkf launch --remote-control` gets: asked for, and the session is Claude.
    public var launchesWithRemoteControl: Bool {
        remoteControl && session.agent == .claude
    }

    /// The `--reviewer` text of `bkf launch`: the other model when the session implements, "This session"
    /// when the session reviews, and nil when there is no independent other model.
    public var reviewerLine: String? {
        guard let other else { return nil }
        return sessionRole == .implementer ? other.summary : "This session"
    }
}
