import AgenticCore

/// The build channel (`BuildChannel`): only `release` is the installed app, and the title marks the rest.
func buildChannelChecks() -> [Outcome] {
    let base = "Agentic"
    return [
        expect("build channel: release is not development",
               !BuildChannel(infoValue: "release").isDevelopment),
        expect("build channel: dev is development", BuildChannel(infoValue: "dev").isDevelopment),
        expect("build channel: a missing key is development", BuildChannel(infoValue: nil).isDevelopment),
        expect("build channel: an empty value is development", BuildChannel(infoValue: "").isDevelopment),
        expect("build channel: Release with a capital is development",
               BuildChannel(infoValue: "Release").isDevelopment),
        expectEqual("build channel: a release title is the base",
                    BuildChannel(infoValue: "release").windowTitle(base: base), base),
        expectEqual("build channel: a development title adds DEV",
                    BuildChannel(infoValue: "dev").windowTitle(base: base), "Agentic — DEV"),
        expectEqual("build channel: the label is DEV", BuildChannel.labelText, "DEV"),
        expectEqual("build channel: the key name", BuildChannel.infoPlistKey, "AgenticBuildChannel"),
        expect("build channel: agenttest is the agent test copy", BuildChannel(infoValue: "agenttest").isAgentTest),
        expect("build channel: AgentTest with capitals is not the agent test copy",
               !BuildChannel(infoValue: "AgentTest").isAgentTest),
        expect("build channel: dev, release and a missing key are not the agent test copy",
               [nil, "dev", "release"].allSatisfy { !BuildChannel(infoValue: $0).isAgentTest }),
        expect("build channel: the agent test copy is development", BuildChannel(infoValue: "agenttest").isDevelopment),
        expect("build channel: the agent test copy never takes the foreground or runs Keep Awake",
               !BuildChannel(infoValue: "agenttest").takesForeground
                   && !BuildChannel(infoValue: "agenttest").runsKeepAwake),
        expect("build channel: every other build takes the foreground and runs Keep Awake",
               [nil, "dev", "release"].allSatisfy {
                   BuildChannel(infoValue: $0).takesForeground && BuildChannel(infoValue: $0).runsKeepAwake
               }),
        expectEqual("build channel: the agent test copy's support folder",
                    BuildChannel(infoValue: "agenttest").supportFolderName, "Agentic-agenttest"),
        expectEqual("build channel: the owner's support folder",
                    BuildChannel(infoValue: "dev").supportFolderName, "Agentic"),
    ]
}
