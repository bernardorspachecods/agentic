import Foundation
import AgenticCore

/// A UTC date, built from its parts so the expected values do not depend on the parser.
func utcDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int, _ second: Int) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
    return calendar.date(from: DateComponents(
        year: year, month: month, day: day, hour: hour, minute: minute, second: second
    )) ?? Date(timeIntervalSince1970: 0)
}

/// `UsageParser.parse` on the sanitized sample: windows, confidence, extra windows and the order.
func usageParserChecks() throws -> [Outcome] {
    try usageSampleChecks() + usagePaceChecks() + usageMessyChecks() + usageRejectChecks()
}

private func usageSampleChecks() throws -> [Outcome] {
    let providers = try UsageParser.parse(Data(sanitizedUsageSample.utf8))
    let snapshot = UsageSnapshot(providers: providers, fetchedAt: Date(timeIntervalSince1970: 0))
    let codex = providers.first { $0.provider == .codex }
    let claude = providers.first { $0.provider == .claude }
    return [
        expectEqual("usage sample: parser keeps the input order", providers.map(\.provider), [.codex, .claude]),
        expectEqual("usage sample: snapshot puts Claude first", snapshot.providers.map(\.provider), [.claude, .codex]),
        expectEqual("usage sample: Codex session percent", codex?.session?.usedPercent, 28),
        expectEqual("usage sample: Codex session length", codex?.session?.windowMinutes, 300),
        expectEqual("usage sample: Codex weekly reset", codex?.weekly?.resetsAt, utcDate(2026, 12, 5, 12, 30, 0)),
        expectEqual("usage sample: Codex updatedAt", codex?.updatedAt, utcDate(2026, 11, 30, 4, 0, 0)),
        expectEqual("usage sample: exact confidence for Codex", codex?.isExact, true),
        expectEqual("usage sample: percent-only confidence for Claude", claude?.isExact, false),
        expectEqual("usage sample: Claude session percent", claude?.session?.usedPercent, 0),
        expectEqual("usage sample: Claude weekly percent", claude?.weekly?.usedPercent, 48),
        expectEqual("usage sample: Claude extra window title", claude?.extraWindows.map(\.title), ["Invented only"]),
        expectEqual("usage sample: extra window percent", claude?.extraWindows.first?.window.usedPercent, 2),
        expectEqual("usage sample: extra window length", claude?.extraWindows.first?.window.windowMinutes, 10080),
        expectEqual("usage sample: Codex has no extra windows", codex?.extraWindows.count, 0),
    ]
}

private func usagePaceChecks() throws -> [Outcome] {
    let providers = try UsageParser.parse(Data(sanitizedUsageSample.utf8))
    let codex = providers.first { $0.provider == .codex }
    let claude = providers.first { $0.provider == .claude }
    return [
        expectEqual("usage pace: Codex session in reserve (negative delta kept)", codex?.sessionPace?.deltaPercent, -12),
        expectEqual("usage pace: Codex session expected percent", codex?.sessionPace?.expectedUsedPercent, 40),
        expectEqual("usage pace: Codex session lasts to reset", codex?.sessionPace?.willLastToReset, true),
        expectEqual("usage pace: Codex session has no eta", codex?.sessionPace?.etaSeconds, nil),
        expectEqual("usage pace: Codex weekly in deficit (positive delta kept)", codex?.weeklyPace?.deltaPercent, 25),
        expectEqual("usage pace: Codex weekly eta", codex?.weeklyPace?.etaSeconds, 90000),
        expectEqual("usage pace: Codex weekly does not last", codex?.weeklyPace?.willLastToReset, false),
        expectEqual("usage pace: Claude has no session pace", claude?.sessionPace, nil),
        expectEqual("usage pace: Claude weekly reserve", claude?.weeklyPace?.deltaPercent, -16),
        expectEqual("usage pace: Claude weekly lasts to reset", claude?.weeklyPace?.willLastToReset, true),
    ]
}

private func usageMessyChecks() throws -> [Outcome] {
    let providers = try UsageParser.parse(Data(messyUsageSample.utf8))
    let claude = providers.first { $0.provider == .claude }
    let codex = providers.first { $0.provider == .codex }
    return [
        expectEqual("usage messy: bad elements do not hide good ones", providers.map(\.provider), [.claude, .codex]),
        expectEqual("usage messy: percent over 100 is kept", claude?.session?.usedPercent, 150),
        expectEqual("usage messy: unparseable reset date gives a nil window", claude?.weekly, nil),
        expectEqual("usage messy: pace missing deltaPercent is nil", claude?.weeklyPace, nil),
        expectEqual("usage messy: pace missing willLastToReset is nil", codex?.sessionPace, nil),
        expectEqual("usage messy: the window next to a bad pace is kept", codex?.session?.usedPercent, 4),
        expectEqual("usage messy: missing windows stay nil", codex?.weekly, nil),
        expectEqual("usage messy: no dataConfidence is not exact", codex?.isExact, false),
    ]
}

private func usageRejectChecks() throws -> [Outcome] {
    let emptyResult = try? UsageParser.parse(Data("[]".utf8))
    return [
        expectEqual("usage reject: empty array gives no providers", emptyResult?.count, 0),
        expectError("usage reject: an object is not an array", CodexBarUsageError.unrecognizedFormat) {
            try UsageParser.parse(Data("{\"provider\":\"codex\"}".utf8))
        },
        expectError("usage reject: null is not an array", CodexBarUsageError.unrecognizedFormat) {
            try UsageParser.parse(Data("null".utf8))
        },
        expectError("usage reject: garbage bytes", CodexBarUsageError.unrecognizedFormat) {
            try UsageParser.parse(Data([0xFF, 0x00, 0x7B, 0x81]))
        },
        expectError("usage reject: empty data", CodexBarUsageError.unrecognizedFormat) {
            try UsageParser.parse(Data())
        },
        expectError("usage reject: only unknown providers", CodexBarUsageError.noKnownProvider) {
            try UsageParser.parse(Data("[{\"provider\":\"invented-tool\",\"usage\":{}}]".utf8))
        },
        expectError("usage reject: a provider without a usage object", CodexBarUsageError.noKnownProvider) {
            try UsageParser.parse(Data("[{\"provider\":\"claude\",\"usage\":\"text\"}]".utf8))
        },
    ]
}
