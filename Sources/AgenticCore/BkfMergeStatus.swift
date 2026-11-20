import Foundation

/// The merge queues as `bkf merge status --json` prints them. `bkf` owns the queue: the app only reads it,
/// to show where each queued task stands. Fields the board does not show are optional, and an unknown
/// state decodes to `other`, so a newer `bkf` never fails the card listing.
public struct BkfMergeStatus: Decodable, Equatable, Sendable {
    /// The only schema number this client reads.
    public static let supportedSchema = 1

    public let schema: Int
    public let store: String
    public let generation: Int
    public let queues: [BkfMergeQueue]

    /// Decodes the status. A schema other than 1 throws `BkfError.unsupportedSchema`; any other text that does
    /// not match the contract throws the `DecodingError` of the field that failed.
    public static func decode(_ data: Data) throws -> BkfMergeStatus {
        let status = try JSONDecoder().decode(BkfMergeStatus.self, from: data)
        guard status.schema == supportedSchema else { throw BkfError.unsupportedSchema(status.schema) }
        return status
    }

    /// The standing of task `id` in the first queue that lists it; nil when no queue lists it.
    public func standing(ofTask id: String) -> MergeStanding? {
        queues.lazy.compactMap { $0.standing(ofTask: id) }.first
    }
}

/// One merge queue: its repo, the target branch and its head, the lock held now, the queued entries and the events.
/// Only the entries matter to the board; a missing list reads as empty.
public struct BkfMergeQueue: Decodable, Equatable, Sendable {
    public let repo: String?
    public let target: String?
    public let targetHead: String?
    public let lock: BkfMergeLock?
    public let entries: [BkfMergeEntry]
    public let events: [BkfMergeEvent]

    enum CodingKeys: String, CodingKey {
        case repo, target, lock, entries, events
        case targetHead = "target_head"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        repo = try container.decodeIfPresent(String.self, forKey: .repo)
        target = try container.decodeIfPresent(String.self, forKey: .target)
        targetHead = try container.decodeIfPresent(String.self, forKey: .targetHead)
        lock = try container.decodeIfPresent(BkfMergeLock.self, forKey: .lock)
        entries = try container.decodeIfPresent([BkfMergeEntry].self, forKey: .entries) ?? []
        events = try container.decodeIfPresent([BkfMergeEvent].self, forKey: .events) ?? []
    }

    /// The standing of `id` among this queue's entries: `yourTurn` for the entry whose turn it is, else the
    /// number of entries at an earlier position. Nil when the task is not queued here.
    func standing(ofTask id: String) -> MergeStanding? {
        guard let entry = entries.first(where: { $0.task == id }) else { return nil }
        if entry.state == .turn { return .yourTurn }
        return .waiting(ahead: entries.filter { $0.position < entry.position }.count)
    }
}

/// One task waiting for its turn in a merge queue. `position` orders the entries; the other values are as `bkf` printed them.
public struct BkfMergeEntry: Decodable, Equatable, Sendable {
    public let position: Int
    public let task: String
    public let branch: String?
    public let worktree: String?
    public let state: BkfMergeState
    public let entered: String?
    public let turnSince: String?
    public let stale: Bool?

    enum CodingKeys: String, CodingKey {
        case position, task, branch, worktree, state, entered, stale
        case turnSince = "turn_since"
    }
}

/// Where a queued entry stands. A state this client does not know decodes to `other` with the text `bkf` printed.
public enum BkfMergeState: Decodable, Equatable, Sendable {
    /// The entry's turn to merge.
    case turn
    case waiting
    case other(String)

    public init(from decoder: Decoder) throws {
        let text = try decoder.singleValueContainer().decode(String.self)
        switch text {
        case "turn": self = .turn
        case "waiting": self = .waiting
        default: self = .other(text)
        }
    }
}

/// The lock a merge holds now: the task, when it was taken, its lease and phase, and whether it is stale.
public struct BkfMergeLock: Decodable, Equatable, Sendable {
    public let task: String?
    public let since: String?
    public let leaseUntil: String?
    public let phase: String?
    public let stale: Bool?

    enum CodingKeys: String, CodingKey {
        case task, since, phase, stale
        case leaseUntil = "lease_until"
    }
}

/// One entry of a queue's history: when it happened, for which task, what event and why.
public struct BkfMergeEvent: Decodable, Equatable, Sendable {
    public let at: String?
    public let task: String?
    public let event: String?
    public let reason: String?
}

/// Where a task in the merge queue stands, as the card shows it.
public enum MergeStanding: Equatable, Sendable {
    /// The task's turn to merge.
    case yourTurn
    /// The task waits, with `ahead` entries before it in the queue.
    case waiting(ahead: Int)

    /// The line the card shows. American English, as every string Core produces.
    public var line: String {
        switch self {
        case .yourTurn: "Your turn to merge"
        case .waiting(let ahead) where ahead == 0: "Next in the merge queue"
        case .waiting(let ahead) where ahead == 1: "1 task ahead in the merge queue"
        case .waiting(let ahead): "\(ahead) tasks ahead in the merge queue"
        }
    }
}
