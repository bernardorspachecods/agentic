import Foundation

/// The kinds of a task as `bkf` names them. A kind this client does not know decodes to `other` with
/// the text `bkf` printed, so a newer `bkf` adding a kind never fails the whole listing.
public enum BkfKind: Decodable, Equatable, Sendable {
    case task
    case handoff
    case coordinator
    case unit
    case crew
    case other(String)

    public init(from decoder: Decoder) throws {
        self = Self.named(try decoder.singleValueContainer().decode(String.self))
    }

    /// The kind `bkf` names `text`, or `other` with the text when it names none of the known kinds.
    public static func named(_ text: String) -> BkfKind {
        switch text {
        case "task": .task
        case "handoff": .handoff
        case "coordinator": .coordinator
        case "unit": .unit
        case "crew": .crew
        default: .other(text)
        }
    }

    /// The text `bkf` uses for the kind: the command word of `bkf task new --kind`.
    public var wireName: String {
        switch self {
        case .task: "task"
        case .handoff: "handoff"
        case .coordinator: "coordinator"
        case .unit: "unit"
        case .crew: "crew"
        case .other(let text): text
        }
    }
}

/// The statuses of a task as `bkf` names them. An unknown status fails to decode.
public enum BkfStatus: String, Decodable, Equatable, Sendable {
    case todo
    case working
    case review
    case done
    case failed
}

/// Why a task needs the user's attention. A reason this client does not know decodes to `other` with the
/// text `bkf` printed, so a newer `bkf` adding a reason never fails the whole listing.
public enum BkfAttentionReason: Decodable, Equatable, Sendable {
    case prompt
    case still
    case overdue
    case gone
    case quota
    case launchFailed
    case escalated
    case paused
    case other(String)

    public init(from decoder: Decoder) throws {
        let text = try decoder.singleValueContainer().decode(String.self)
        switch text {
        case "prompt": self = .prompt
        case "still": self = .still
        case "overdue": self = .overdue
        case "gone": self = .gone
        case "quota": self = .quota
        case "launch-failed": self = .launchFailed
        case "escalated": self = .escalated
        case "paused": self = .paused
        default: self = .other(text)
        }
    }
}

/// Why a task needs attention, when it does: `since` and `note` are as `bkf` printed them.
public struct BkfAttention: Decodable, Equatable, Sendable {
    public let reason: BkfAttentionReason
    public let since: String
    public let note: String?
}

/// The agent session of a task. Each value is a string or null, as `bkf` printed it.
public struct BkfSession: Decodable, Equatable, Sendable {
    public let agent: String?
    public let model: String?
    public let effort: String?
    public let reviewer: String?
    public let tmuxSession: String?
    public let tmuxWindow: String?

    enum CodingKeys: String, CodingKey {
        case agent, model, effort, reviewer
        case tmuxSession = "tmux_session"
        case tmuxWindow = "tmux_window"
    }
}

/// The git worktree of a task: its absolute path, branch and head.
public struct BkfWorktree: Decodable, Equatable, Sendable {
    public let path: String?
    public let branch: String?
    public let head: String?
}

/// One task as `bkf task list --json` prints it. Times are the UTC `YYYY-MM-DDTHH:MM:SSZ` text
/// `bkf` wrote, kept as text.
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
    public let worktree: BkfWorktree?
    public let runDir: String?
    public let exit: Int?
    public let note: String?
    public let created: String
    public let updated: String

    enum CodingKeys: String, CodingKey {
        case schema, id, kind, parent, repo, title, body, source, status, attention
        case session, worktree, exit, note, created, updated
        case runDir = "run_dir"
    }
}

/// The whole listing: the store folder, its generation, the tasks and the ids of the files that
/// could not be read. Decode it with `decode(_:)`, which checks the schema numbers.
public struct BkfTaskListing: Decodable, Equatable, Sendable {
    /// The only schema number this client reads.
    public static let supportedSchema = 1

    public let schema: Int
    public let store: String
    public let generation: Int
    public let tasks: [BkfTask]
    public let unreadable: [String]

    /// Decodes the listing. A listing or a task whose schema is not 1 throws
    /// `BkfError.unsupportedSchema`, and any text that does not match the contract throws the
    /// `DecodingError` of the field that failed.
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
