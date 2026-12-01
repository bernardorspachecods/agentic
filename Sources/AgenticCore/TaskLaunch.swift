import Foundation

public enum TaskImplementer: String, CaseIterable, Equatable, Sendable {
    case claude
    case codex

    public var displayName: String {
        switch self {
        case .claude: "Claude"
        case .codex: "Codex"
        }
    }
}

public enum SessionRole: String, CaseIterable, Equatable, Sendable {
    case implementer
    case reviewer

    public var other: SessionRole {
        self == .implementer ? .reviewer : .implementer
    }
}

public enum TaskLaunchError: Error, Equatable, Sendable {
    case invalidModel(String)
    case invalidEffort(String)
}

public struct RoleChoice: Equatable, Sendable {
    public let agent: TaskImplementer
    public let model: String
    public let effort: String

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

    public var summary: String {
        "\(agent.displayName) \(model) (\(effort))"
    }
}

public struct TaskLaunchOptions: Equatable, Sendable {
    public let mode: TaskMode
    public let sessionRole: SessionRole
    public let session: RoleChoice
    public let other: RoleChoice?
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

    public var launchesWithRemoteControl: Bool {
        remoteControl && session.agent == .claude
    }

    public var reviewerLine: String? {
        guard let other else { return nil }
        return sessionRole == .implementer ? other.summary : "This session"
    }
}
