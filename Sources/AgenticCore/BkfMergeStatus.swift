import Foundation

public struct BkfMergeStatus: Decodable, Equatable, Sendable {
    public static let supportedSchema = 1

    public let schema: Int
    public let store: String
    public let generation: Int
    public let queues: [BkfMergeQueue]

    public static func decode(_ data: Data) throws -> BkfMergeStatus {
        let status = try JSONDecoder().decode(BkfMergeStatus.self, from: data)
        guard status.schema == supportedSchema else { throw BkfError.unsupportedSchema(status.schema) }
        return status
    }

    public func standing(ofTask id: String) -> MergeStanding? {
        queues.lazy.compactMap { $0.standing(ofTask: id) }.first
    }
}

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

    func standing(ofTask id: String) -> MergeStanding? {
        guard let entry = entries.first(where: { $0.task == id }) else { return nil }
        if entry.state == .turn { return .yourTurn }
        return .waiting(ahead: entries.filter { $0.position < entry.position }.count)
    }
}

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

public enum BkfMergeState: Decodable, Equatable, Sendable {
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

public struct BkfMergeEvent: Decodable, Equatable, Sendable {
    public let at: String?
    public let task: String?
    public let event: String?
    public let reason: String?
}

public enum MergeStanding: Equatable, Sendable {
    case yourTurn
    case waiting(ahead: Int)

    public var line: String {
        switch self {
        case .yourTurn: "Your turn to merge"
        case .waiting(let ahead) where ahead == 0: "Next in the merge queue"
        case .waiting(let ahead) where ahead == 1: "1 task ahead in the merge queue"
        case .waiting(let ahead): "\(ahead) tasks ahead in the merge queue"
        }
    }
}
