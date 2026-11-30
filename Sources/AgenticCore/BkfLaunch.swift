import Foundation

/// The agents `bkf launch` can start.
public enum BkfAgent: String, Equatable, Sendable {
    case claude
    case codex

    /// The `bkf` agent that runs an implementer. The one mapping: the board's Start and `SessionLaunch` both use it.
    public static func agent(for implementer: TaskImplementer) -> BkfAgent {
        switch implementer {
        case .claude: .claude
        case .codex: .codex
        }
    }
}

/// One `bkf launch`. A nil `task` launches with `--no-task`. Optional values are passed only when set.
public struct BkfLaunchRequest: Equatable, Sendable {
    public let agent: BkfAgent
    public let dir: String
    public let task: String?
    public let promptFile: String?
    public let model: String?
    public let effort: String?
    public let reviewer: String?
    public let size: TerminalSize?
    public let remoteControl: Bool

    public init(
        agent: BkfAgent, dir: String, task: String? = nil, promptFile: String? = nil,
        model: String? = nil, effort: String? = nil, reviewer: String? = nil, size: TerminalSize? = nil,
        remoteControl: Bool = false
    ) {
        self.agent = agent
        self.dir = dir
        self.task = task
        self.promptFile = promptFile
        self.model = model
        self.effort = effort
        self.reviewer = reviewer
        self.size = size
        self.remoteControl = remoteControl
    }
}

/// What `bkf launch --json` printed: the task (or nil), the tmux session and window, and the
/// worktree and branch when there are any. `needsAttach` says no client displays the session.
public struct BkfLaunchOutcome: Decodable, Equatable, Sendable {
    public let task: String?
    public let session: String
    public let window: String
    public let worktree: String?
    public let branch: String?
    public let needsAttach: Bool

    enum CodingKeys: String, CodingKey {
        case task, session, window, worktree, branch
        case needsAttach = "needs_attach"
    }
}
