import Foundation
import AgenticCore

private let personalTexts = ["someone@example.invalid", "@", "Invented Plan", "401"]

func usagePrivacyChecks() throws -> [Outcome] {
    let usage = try parsedUsage(claudeUsageSample, .claude).get()
    let described = String(describing: usage) + String(describing: parsedUsage(codexExpiredSample, .codex))
    let leaked = personalTexts.filter { described.contains($0) }
    let undetected = personalTexts.filter { !(claudeUsageSample + codexExpiredSample).contains($0) }
    return [
        expect("usage privacy: no personal text in a result", leaked.isEmpty, "found \(leaked.joined(separator: ", "))"),
        expect("usage privacy: the samples hold every personal text", undetected.isEmpty,
               "missing \(undetected.joined(separator: ", "))"),
        expectEqual("usage privacy: ProviderUsage has only the agreed fields",
                    fieldNames(of: usage), ["session", "weekly", "extraWindows", "isExact"]),
        expectEqual("usage privacy: UsageWindow has only the agreed fields",
                    usage.session.map(fieldNames(of:)) ?? [], ["usedPercent", "resetsAt", "windowMinutes"]),
    ]
}

private func fieldNames(of value: Any) -> [String] {
    Mirror(reflecting: value).children.compactMap(\.label)
}
