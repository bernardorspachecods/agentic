import Foundation
import AgenticCore

func parsedUsage(_ sample: String, _ provider: UsageProvider) -> Result<ProviderUsage, CodexBarUsageError> {
    UsageParser.parse(Data(sample.utf8), provider: provider)
}

func usageParserChecks() throws -> [Outcome] {
    let claude = try parsedUsage(claudeUsageSample, .claude).get()
    let agy = try parsedUsage(antigravityUsageSample, .antigravity).get()
    return [
        expectEqual("usage Claude: session is the 5-hour window", claude.session?.usedPercent, 9),
        expectEqual("usage Claude: weekly is the 7-day window, not the model-scoped one", claude.weekly?.usedPercent, 15),
        expectEqual("usage Claude: the reset is read", claude.weekly?.resetsAt, usageDate("2026-12-19T15:00:00Z")),
        expectEqual("usage Claude: the model-scoped window is extra", claude.extraWindows.map(\.title), ["Fable only"]),
        expectEqual("usage Claude: percent-only data is not exact", claude.isExact, false),
        expectEqual("usage Antigravity: session is Gemini's 5-hour window while primary is the weekly one",
                    agy.session?.usedPercent, 2),
        expectEqual("usage Antigravity: weekly is Gemini's 7-day window",
                    agy.weekly.map { UsageFormat.percent($0.usedPercent) }, 100),
        expectEqual("usage Antigravity: the windows of other models are extra, without a reset",
                    agy.extraWindows.map(\.title), ["Claude/GPT 5-hour", "Claude/GPT weekly"]),
    ] + usageShapeChecks() + usageRejectChecks()
}

func usageDate(_ text: String) -> Date? {
    ISO8601DateFormatter().date(from: text)
}

private func usageShapeChecks() -> [Outcome] {
    let session = #"{"usedPercent":4,"windowMinutes":300,"resetsAt":"2026-12-14T18:50:00.250Z"}"#
    let weekly = #"{"usedPercent":150,"windowMinutes":10080,"resetsAt":"2026-12-19T15:00:00Z"}"#
    let swapped = try? parsedUsage(claudeSample(primary: weekly, secondary: session), .claude).get()
    let idle = try? parsedUsage(
        claudeSample(primary: #"{"usedPercent":0,"windowMinutes":300}"#, secondary: "null"), .claude).get()
    let badDate = try? parsedUsage(
        claudeSample(primary: #"{"usedPercent":7,"windowMinutes":300,"resetsAt":"soon"}"#, secondary: weekly), .claude).get()
    return [
        expectEqual("usage shape: swapped windows keep their session", swapped?.session?.usedPercent, 4),
        expectEqual("usage shape: swapped windows keep their weekly, above 100 too", swapped?.weekly?.usedPercent, 150),
        expect("usage shape: a reset with fractional seconds is read", swapped?.session?.resetsAt != nil),
        expectEqual("usage shape: a window with no reset is still a window",
                    idle?.session, UsageWindow(usedPercent: 0, resetsAt: nil, windowMinutes: 300)),
        expect("usage shape: a missing window stays missing", idle != nil && idle?.weekly == nil),
        expectEqual("usage shape: an unreadable reset keeps the percentage", badDate?.session?.usedPercent, 7),
        expectEqual("usage shape: one bad element does not hide the good one",
                    try? parsedUsage("[1,{\"provider\":\"claude\"}," + claudeUsageSample.dropFirst(), .claude).get().session?.usedPercent, 9),
    ]
}

private func usageRejectChecks() -> [Outcome] {
    let unknownLengths = claudeSample(
        primary: #"{"usedPercent":4,"windowMinutes":60}"#, secondary: #"{"usedPercent":true,"windowMinutes":300}"#)
    return [
        expectEqual("usage reject: an error entry is a failed provider", parsedUsage(codexExpiredSample, .codex), .failure(.providerFailed)),
        expectEqual("usage reject: no entry is not configured", parsedUsage("[]", .claude), .failure(.notConfigured)),
        expectEqual("usage reject: another provider's entry is not this one's",
                    parsedUsage(claudeUsageSample, .codex), .failure(.notConfigured)),
        expectEqual("usage reject: no 5-hour and no 7-day window", parsedUsage(unknownLengths, .claude), .failure(.unrecognizedFormat)),
        expectEqual("usage reject: usage that is not an object",
                    parsedUsage(#"[{"provider":"claude","usage":"text"}]"#, .claude), .failure(.unrecognizedFormat)),
        expectEqual("usage reject: an object is not an array",
                    parsedUsage(#"{"provider":"claude"}"#, .claude), .failure(.unrecognizedFormat)),
        expectEqual("usage reject: empty output", parsedUsage("", .claude), .failure(.unrecognizedFormat)),
        expectEqual("usage reject: garbage bytes",
                    UsageParser.parse(Data([0xFF, 0x00, 0x7B, 0x81]), provider: .claude), .failure(.unrecognizedFormat)),
    ]
}
