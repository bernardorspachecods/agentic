import Foundation
import AgenticCore

/// `UsageVisibility`: the default, stored values, and the rule that one provider always stays shown.
func usageVisibilityChecks() -> [Outcome] {
    var both = UsageVisibility(storedClaude: true, storedCodex: true)
    both.set(.claude, shown: false)
    var last = both
    last.set(.codex, shown: false)
    return [
        expectEqual("usage visibility: nothing stored shows Claude only",
                    UsageVisibility(storedClaude: nil, storedCodex: nil).providers, [.claude]),
        expectEqual("usage visibility: both hidden falls back to the default",
                    UsageVisibility(storedClaude: false, storedCodex: false), .standard),
        expectEqual("usage visibility: stored pair is kept",
                    UsageVisibility(storedClaude: false, storedCodex: true).providers, [.codex]),
        expectEqual("usage visibility: order is Claude then Codex",
                    UsageVisibility(storedClaude: true, storedCodex: true).providers, [.claude, .codex]),
        expectEqual("usage visibility: hiding one of two works", both.providers, [.codex]),
        expectEqual("usage visibility: hiding the last one is ignored", last.providers, [.codex]),
        expect("usage visibility: the last one cannot change", !last.canChange(.codex)),
        expect("usage visibility: a hidden one can be shown", last.canChange(.claude)),
    ]
}

/// Failed providers are read from the `error` entries only, and never cover a provider with usage.
func usageFailedProviderChecks() throws -> [Outcome] {
    let shell = URL(fileURLWithPath: "/bin/sh")
    let partial = CodexBarRecorder { ProcessResult(status: 1, stdout: partialUsageSample, stderr: "") }
    let snapshot = try CodexBarUsage(executable: shell, runner: partial).fetch()
    let full = UsageSnapshot(providers: try UsageParser.parse(Data(sanitizedUsageSample.utf8)),
                             failedProviders: [.codex], fetchedAt: Date(timeIntervalSince1970: 0))
    return [
        expectEqual("usage failed: an error entry is a failed provider",
                    UsageParser.failedProviders(Data(partialUsageSample.utf8)), [.codex]),
        expectEqual("usage failed: the fetch carries it", snapshot.failedProviders, [.codex]),
        expectEqual("usage failed: a provider with usage is never failed", full.failedProviders, []),
        expectEqual("usage failed: unreadable output gives none", UsageParser.failedProviders(Data("{".utf8)), []),
    ]
}

/// `CodexLogin.script` runs `codex login` typed into a new iTerm window, with the path escaped.
func codexLoginChecks() -> [Outcome] {
    let script = CodexLogin.script(codex: URL(fileURLWithPath: "/opt/homebrew/bin/codex"))
    let quoted = CodexLogin.script(codex: URL(fileURLWithPath: "/tmp/it's \"here\"/codex"))
    return [
        expect("codex login: opens a window with the default profile",
               script.contains("create window with default profile")),
        expect("codex login: types the login command",
               script.contains("write text \"'/opt/homebrew/bin/codex' login\"")),
        expect("codex login: quotes and backslashes are escaped",
               quoted.contains(#"write text "'/tmp/it'\\''s \"here\"/codex' login""#), quoted),
        expectEqual("codex locator: default candidates in order",
                    CodexLocator.candidates, ["/opt/homebrew/bin/codex", "/usr/local/bin/codex"]),
    ]
}
