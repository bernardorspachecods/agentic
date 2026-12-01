import Foundation

public enum BkfAgent: String, Equatable, Sendable {
    case claude
    case codex

    public static func agent(for implementer: TaskImplementer) -> BkfAgent {
        switch implementer {
        case .claude: .claude
        case .codex: .codex
        }
    }
}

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
