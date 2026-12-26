public struct BuildChannel: Equatable, Sendable {
    public static let infoPlistKey = "AgenticBuildChannel"
    public static let agentTestValue = "agenttest"

    public let infoValue: String?

    public init(infoValue: String?) {
        self.infoValue = infoValue
    }

    public var isAgentTest: Bool {
        infoValue == Self.agentTestValue
    }

    public var takesForeground: Bool {
        !isAgentTest
    }

    public var runsKeepAwake: Bool {
        !isAgentTest
    }

    public var switchesDevlabLights: Bool {
        !isAgentTest
    }

    public var supportFolderName: String {
        isAgentTest ? "Agentic-agenttest" : "Agentic"
    }
}
