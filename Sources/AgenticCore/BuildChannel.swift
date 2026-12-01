public struct BuildChannel: Equatable, Sendable {
    public static let infoPlistKey = "AgenticBuildChannel"
    public static let releaseValue = "release"
    public static let agentTestValue = "agenttest"
    public static let labelText = "DEV"

    public let infoValue: String?

    public init(infoValue: String?) {
        self.infoValue = infoValue
    }

    public var isDevelopment: Bool {
        infoValue != Self.releaseValue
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

    public var supportFolderName: String {
        isAgentTest ? "Agentic-agenttest" : "Agentic"
    }

    public func windowTitle(base: String) -> String {
        isDevelopment ? "\(base) — \(Self.labelText)" : base
    }
}
