import Foundation
import AgenticCore

let antigravityUsageSample = """
[{"provider":"antigravity","usage":{"primary":{"resetsAt":"2026-12-07T22:19:46Z","usedPercent":72.5,"windowMinutes":300},\
"secondary":{"resetsAt":"1970-01-01T00:00:00Z","usedPercent":0,"windowMinutes":300},\
"extraRateWindows":[{"title":"Gemini weekly","window":{"resetsAt":"2026-12-14T17:19:46Z","usedPercent":18.5,"windowMinutes":10080}}]}}]
"""

func antigravityUsageChecks() throws -> [Outcome] {
    let parsed = try UsageParser.parse(Data(antigravityUsageSample.utf8))
    let shell = URL(fileURLWithPath: "/bin/sh")
    let both = CodexBarRecorder { ProcessResult(status: 0, stdout: sanitizedUsageSample, stderr: "") }
    let withAgy = try CodexBarUsage(executable: shell, runner: both).fetch(includingAntigravity: true)
    let without = try CodexBarUsage(executable: shell, runner: CodexBarRecorder {
        ProcessResult(status: 0, stdout: sanitizedUsageSample, stderr: "")
    }).fetch(includingAntigravity: false)
    let start = Date(timeIntervalSince1970: 0)
    let week = UsageWindow(usedPercent: 20, resetsAt: start.addingTimeInterval(6 * 86_400), windowMinutes: 10_080)
    let calm = UsageWindow(usedPercent: 10, resetsAt: start.addingTimeInterval(3_600), windowMinutes: 300)
    let estimated = try CodexBarUsage(executable: shell, runner: CodexBarRecorder {
        ProcessResult(status: 0, stdout: antigravityUsageSample, stderr: "")
    }, now: { ISO8601DateFormatter().date(from: "2026-12-07T21:00:00Z")! }).fetch(includingAntigravity: true)
    var visibility = UsageVisibility(storedClaude: true, storedCodex: false, storedAntigravity: true)
    visibility.set(.claude, shown: false)
    return [
        expectEqual("antigravity: the provider is read", parsed.map(\.provider), [.antigravity]),
        expectEqual("antigravity: session is the Gemini 5-hour window", parsed.first?.session?.usedPercent, 72.5),
        expectEqual("antigravity: weekly is the Gemini weekly window", parsed.first?.weekly?.windowMinutes, 10080),
        expectEqual("antigravity: a second call asks for it",
                    both.calls.map(\.arguments), [CodexBarUsage.arguments, CodexBarUsage.antigravityArguments]),
        expectEqual("antigravity: missing from its call marks it failed", withAgy.failedProviders, [.antigravity]),
        expectEqual("antigravity: not asked means no failure", without.failedProviders, []),
        expectEqual("antigravity pace: 20% after one day of seven runs out early",
                    UsagePace.estimate(week, now: start)?.willLastToReset, false),
        expectEqual("antigravity pace: 10% after four of five hours lasts",
                    UsagePace.estimate(calm, now: start)?.willLastToReset, true),
        expect("antigravity pace: a window already reset has none",
               UsagePace.estimate(week, now: start.addingTimeInterval(7 * 86_400)) == nil),
        expect("antigravity pace: the fetch estimates it",
               estimated.providers.first { $0.provider == .antigravity }?.weeklyPace != nil),
        expectEqual("antigravity: off by default",
                    UsageVisibility(storedClaude: nil, storedCodex: nil).providers, [.claude]),
        expectEqual("antigravity: it can be the only one shown", visibility.providers, [.antigravity]),
        expect("antigravity: the last one shown cannot change", !visibility.canChange(.antigravity)),
    ]
}
