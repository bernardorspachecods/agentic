import AgenticCore

func buildChannelChecks() -> [Outcome] {
    return [
        expectEqual("build channel: the key name", BuildChannel.infoPlistKey, "AgenticBuildChannel"),
        expect("build channel: agenttest is the agent test copy", BuildChannel(infoValue: "agenttest").isAgentTest),
        expect("build channel: AgentTest with capitals is not the agent test copy",
               !BuildChannel(infoValue: "AgentTest").isAgentTest),
        expect("build channel: dev, release and a missing key are not the agent test copy",
               [nil, "dev", "release"].allSatisfy { !BuildChannel(infoValue: $0).isAgentTest }),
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
