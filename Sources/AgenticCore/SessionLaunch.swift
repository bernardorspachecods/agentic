import Foundation

public struct SessionLaunch: Equatable, Sendable {
    public static let agent = TaskImplementer.claude

    public let model: String

    public init(model: String) throws {
        guard RoleChoice.isSafeShape(model) else {
            throw TaskLaunchError.invalidModel(model)
        }
        self.model = model
    }

    public func request(folder: String, size: TerminalSize?) -> BkfLaunchRequest {
        BkfLaunchRequest(
            agent: BkfAgent.agent(for: Self.agent), dir: folder, worktree: .auto, model: model, size: size
        )
    }
}
