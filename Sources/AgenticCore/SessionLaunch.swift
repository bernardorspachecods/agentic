import Foundation

public struct SessionLaunch: Equatable, Sendable {
    public let agent: TaskImplementer
    public let model: String?
    public let effort: String?

    public static let standard = SessionLaunch(checked: .claude, model: nil, effort: nil)

    public init(agent: TaskImplementer, model: String? = nil, effort: String? = nil) throws {
        if let model, !RoleChoice.isSafeShape(model) {
            throw TaskLaunchError.invalidModel(model)
        }
        if let effort, !RoleChoice.isSafeShape(effort) {
            throw TaskLaunchError.invalidEffort(effort)
        }
        self.init(checked: agent, model: model, effort: effort)
    }

    private init(checked agent: TaskImplementer, model: String?, effort: String?) {
        self.agent = agent
        self.model = model
        self.effort = effort
    }

    public func request(folder: String, size: TerminalSize?) -> BkfLaunchRequest {
        BkfLaunchRequest(
            agent: BkfAgent.agent(for: agent), dir: folder, model: model, effort: effort, size: size
        )
    }
}
