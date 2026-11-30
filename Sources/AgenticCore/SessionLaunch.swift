import Foundation

/// The session a repo's "Open" action starts: the agent, and an optional model and effort. A nil model or
/// effort is not passed to `bkf`, so the agent uses its own default. `standard` is the only place that says
/// which agent is opened; a model or an effort that is set has the shape `RoleChoice` accepts.
public struct SessionLaunch: Equatable, Sendable {
    public let agent: TaskImplementer
    public let model: String?
    public let effort: String?

    /// Claude with no model and no effort: what "Open Claude" opens.
    public static let standard = SessionLaunch(checked: .claude, model: nil, effort: nil)

    /// Throws the refusal of `RoleChoice` when the model or the effort is not in the safe shape.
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

    /// The `bkf launch` request that opens this session in `folder`: no task and no prompt.
    public func request(folder: String, size: TerminalSize?) -> BkfLaunchRequest {
        BkfLaunchRequest(
            agent: BkfAgent.agent(for: agent), dir: folder, model: model, effort: effort, size: size
        )
    }
}
