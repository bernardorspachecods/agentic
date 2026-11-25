import Foundation

/// The kinds of a task as `bkf` names them. A kind this client does not know decodes to `other` with
/// the text `bkf` printed, so a newer `bkf` adding a kind never fails the whole listing.
public enum BkfKind: Decodable, Equatable, Sendable {
    case task
    case handoff
    case unit
    case other(String)

    public init(from decoder: Decoder) throws {
        self = Self.named(try decoder.singleValueContainer().decode(String.self))
    }

    /// The kind `bkf` names `text`, or `other` with the text when it names none of the known kinds.
    public static func named(_ text: String) -> BkfKind {
        switch text {
        case "task": .task
        case "handoff": .handoff
        case "unit": .unit
        default: .other(text)
        }
    }

    /// The text `bkf` uses for the kind: the command word of `bkf task new --kind`.
    public var wireName: String {
        switch self {
        case .task: "task"
        case .handoff: "handoff"
        case .unit: "unit"
        case .other(let text): text
        }
    }
}

/// The statuses of a task as `bkf` names them. An unknown status fails to decode. `review` and `done` are
/// legacy: `bkf` no longer writes them, but a store still holding them must list without failing.
public enum BkfStatus: String, Decodable, Equatable, Sendable {
    case todo
    case working
    /// The owner moved the task into the merge queue; `bkf` names it `to-merge`.
    case toMerge = "to-merge"
    case failed
    /// Legacy: the task waits for the owner's review. The board shows it in Working.
    case review
    /// Legacy: the task is finished. The board shows no card for it.
    case done
    /// A working task whose session ended without landing. `bkf` lists it only with `--all` or `--status ended`;
    /// the board shows no card for it.
    case ended
}

/// Why a task needs the user's attention. A reason this client does not know decodes to `other` with the
/// text `bkf` printed, so a newer `bkf` adding a reason never fails the whole listing.
public enum BkfAttentionReason: Decodable, Equatable, Sendable {
    case prompt
    case quota
    case launchFailed
    case escalated
    case paused
    /// The merge of a task in the merge queue failed; `bkf` prints the reason as the attention note.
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

/// Why a task needs attention, when it does: `since` and `note` are as `bkf` printed them.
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

/// The agent session of a task. Each value is a string or null, as `bkf` printed it.
public struct BkfSession: Decodable, Equatable, Sendable {
    public let agent: String?
    public let model: String?
    public let effort: String?
    public let reviewer: String?
    public let tmuxSession: String?
    public let tmuxWindow: String?
    /// The current interactive Claude Code UUID, when BKF has linked one to this card.
    public let claudeSessionId: String?

    enum CodingKeys: String, CodingKey {
        case agent, model, effort, reviewer
        case tmuxSession = "tmux_session"
        case tmuxWindow = "tmux_window"
        case claudeSessionId = "claude_session_id"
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
    /// The supported live Claude observation attached only to a Board display copy, never stored by BKF.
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

    /// A copy with a derived status and attention, leaving the task store's workflow data untouched.
    public func showing(attention: BkfAttention?, claudeStatus: ClaudeSessionStatus? = nil) -> BkfTask {
        BkfTask(
            schema: schema, id: id, kind: kind, parent: parent, repo: repo, title: title, body: body,
            source: source, status: status, attention: attention, session: session,
            observedClaudeStatus: claudeStatus, worktree: worktree,
            runDir: runDir, exit: exit, note: note, created: created, updated: updated
        )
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
