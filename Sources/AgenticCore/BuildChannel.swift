/// Which build produced the running app, read from the bundle's `AgenticBuildChannel` key. Only the
/// exact value `release` is the installed app; every other value, a missing key, or no bundle at all
/// counts as development, so the app fails towards showing DEV.
public struct BuildChannel: Equatable, Sendable {
    /// The custom key `scripts/build-app.sh` writes into the bundle's Info.plist.
    public static let infoPlistKey = "AgenticBuildChannel"
    public static let releaseValue = "release"
    /// The copy agents drive in the background while the owner keeps working
    /// (`scripts/build-app.sh agenttest`).
    public static let agentTestValue = "agenttest"
    public static let labelText = "DEV"

    public let infoValue: String?

    public init(infoValue: String?) {
        self.infoValue = infoValue
    }

    /// Case-sensitive on purpose: `Release` or an empty value is not the release channel.
    public var isDevelopment: Bool {
        infoValue != Self.releaseValue
    }

    public var isAgentTest: Bool {
        infoValue == Self.agentTestValue
    }

    /// Whether the app may activate itself and bring its windows to the front. The agent test copy
    /// never does, so driving it never takes the owner's focus.
    public var takesForeground: Bool {
        !isAgentTest
    }

    /// Whether Keep Awake may hold a power assertion. The agent test copy never does, so it cannot keep
    /// the Mac awake beside the owner's own app.
    public var runsKeepAwake: Bool {
        !isAgentTest
    }

    /// The folder under Application Support that holds the app's files. The agent test copy has its
    /// own, so it never writes into the owner's repo list.
    public var supportFolderName: String {
        isAgentTest ? "Agentic-agenttest" : "Agentic"
    }

    /// The window title with the DEV marker appended for development builds.
    public func windowTitle(base: String) -> String {
        isDevelopment ? "\(base) — \(Self.labelText)" : base
    }
}
