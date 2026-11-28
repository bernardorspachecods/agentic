import Foundation
import AgenticCore

/// A value that really stores the text, so the detector can be shown to find a leak.
private struct LeakingControl {
    let accountEmail: String
}

/// The text that must never appear in a decoded usage snapshot: the invented e-mail, plan, ids and
/// credits from `sampleWithPersonalFields`, and any `@`.
private let personalTexts = [
    "someone@example.invalid", "@", "Invented Plan", "invented-account", "invented-grant", "12345", "0.0.0-invented",
]

/// The privacy rule: a decoded snapshot holds no personal field. The check reflects over the whole
/// value (through its description, which lists every stored field) and over the field names.
func usagePrivacyChecks() throws -> [Outcome] {
    let providers = try UsageParser.parse(Data(sampleWithPersonalFields.utf8))
    let snapshot = UsageSnapshot(providers: providers, fetchedAt: Date(timeIntervalSince1970: 0))
    let described = String(describing: snapshot)
    let leaked = personalTexts.filter { described.contains($0) }
    let control = String(describing: LeakingControl(accountEmail: "someone@example.invalid"))
    return [
        expect("usage privacy: no personal text in the snapshot",
               leaked.isEmpty, "found \(leaked.joined(separator: ", "))"),
        expect("usage privacy: the detector finds a stored e-mail",
               control.contains("someone@example.invalid"), "the control was not detected"),
        expectEqual("usage privacy: ProviderUsage has only the agreed fields",
                    fieldNames(of: providers[0]),
                    ["provider", "session", "weekly", "extraWindows", "sessionPace", "weeklyPace", "isExact", "updatedAt"]),
        expectEqual("usage privacy: UsageSnapshot has only the agreed fields",
                    fieldNames(of: snapshot),
                    ["providers", "failedProviders", "fetchedAt"]),
        expectEqual("usage privacy: UsageWindow has only the agreed fields",
                    providers[0].session.map(fieldNames(of:)) ?? [],
                    ["usedPercent", "resetsAt", "windowMinutes"]),
    ]
}

private func fieldNames(of value: Any) -> [String] {
    Mirror(reflecting: value).children.compactMap(\.label)
}
