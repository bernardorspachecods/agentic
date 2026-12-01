import Foundation

public enum BkfKind: Decodable, Equatable, Sendable {
    case task
    case handoff
    case unit
    case other(String)

    public init(from decoder: Decoder) throws {
        self = Self.named(try decoder.singleValueContainer().decode(String.self))
    }

    public static func named(_ text: String) -> BkfKind {
        switch text {
        case "task": .task
        case "handoff": .handoff
        case "unit": .unit
        default: .other(text)
        }
    }

    public var wireName: String {
        switch self {
        case .task: "task"
        case .handoff: "handoff"
        case .unit: "unit"
        case .other(let text): text
        }
    }
}

public enum BkfStatus: String, Decodable, Equatable, Sendable {
    case todo
    case working
    case toMerge = "to-merge"
    case failed
    case review
    case done
    case ended
}

public enum BkfAttentionReason: Decodable, Equatable, Sendable {
    case prompt
    case quota
    case launchFailed
    case escalated
    case paused
    case mergeFailed
    case other(String)

    public init(from decoder: Decoder) throws {
        let text = try decoder.singleValueContainer().decode(String.self)
        switch text {
        case "prompt": self = .prompt
        case "quota": self = .quota
        case "launch-failed": self = .launchFailed
        case "escalated": self = .escalated
        case "paused": self = .paused
        case "merge-failed": self = .mergeFailed
        default: self = .other(text)
        }
    }
}

public struct BkfAttention: Decodable, Equatable, Sendable {
    public let reason: BkfAttentionReason
    public let since: String
    public let note: String?

    public init(reason: BkfAttentionReason, since: String, note: String?) {
        self.reason = reason
        self.since = since
        self.note = note
    }
}

public struct BkfSession: Decodable, Equatable, Sendable {
    public let agent: String?
    public let model: String?
    public let effort: String?
    public let reviewer: String?
    public let tmuxSession: String?
    public let tmuxWindow: String?
    public let claudeSessionId: String?

    enum CodingKeys: String, CodingKey {
        case agent, model, effort, reviewer
        case tmuxSession = "tmux_session"
        case tmuxWindow = "tmux_window"
        case claudeSessionId = "claude_session_id"
    }
}

public struct BkfWorktree: Decodable, Equatable, Sendable {
    public let path: String?
    public let branch: String?
    public let head: String?
}

public struct BkfTask: Decodable, Equatable, Sendable, Identifiable {
    public let schema: Int
    public let id: String
    public let kind: BkfKind
    public let parent: String?
    public let repo: String
    public let title: String
    public let body: String
    public let source: String?
    public let status: BkfStatus
    public let attention: BkfAttention?
    public let session: BkfSession?
    public let observedClaudeStatus: ClaudeSessionStatus?
    public let worktree: BkfWorktree?
    public let runDir: String?
    public let exit: Int?
    public let note: String?
    public let created: String
    public let updated: String

    enum CodingKeys: String, CodingKey {
        case schema, id, kind, parent, repo, title, body, source, status, attention
        case session, worktree, exit, note, created, updated
        case observedClaudeStatus = "observed_claude_status"
        case runDir = "run_dir"
    }

    public func showing(attention: BkfAttention?, claudeStatus: ClaudeSessionStatus? = nil) -> BkfTask {
        BkfTask(
            schema: schema, id: id, kind: kind, parent: parent, repo: repo, title: title, body: body,
            source: source, status: status, attention: attention, session: session,
            observedClaudeStatus: claudeStatus, worktree: worktree,
            runDir: runDir, exit: exit, note: note, created: created, updated: updated
        )
    }
}

public struct BkfTaskListing: Decodable, Equatable, Sendable {
    public static let supportedSchema = 1

    public let schema: Int
    public let store: String
    public let generation: Int
    public let tasks: [BkfTask]
    public let unreadable: [String]

    public static func decode(_ data: Data) throws -> BkfTaskListing {
        let header = try JSONDecoder().decode(SchemaHeader.self, from: data)
        guard header.schema == supportedSchema else { throw BkfError.unsupportedSchema(header.schema) }
        let listing = try JSONDecoder().decode(BkfTaskListing.self, from: data)
        if let other = listing.tasks.first(where: { $0.schema != supportedSchema }) {
            throw BkfError.unsupportedSchema(other.schema)
        }
        return listing
    }

    private struct SchemaHeader: Decodable {
        let schema: Int
    }
}
