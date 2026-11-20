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
    ]
}
