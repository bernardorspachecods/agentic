import Foundation

/// Reads the output of `codexbar usage --provider both --json` into `ProviderUsage` values.
/// The format is not a contract, so the parser is tolerant: an element it cannot use is skipped,
/// a field it cannot read is nil, and no value is guessed. Only numeric fields are decoded for
/// pace and percentages; English text in the output is never read.
public enum UsageParser {
    public static func parse(_ data: Data) throws -> [ProviderUsage] {
        guard let elements = (try? JSONSerialization.jsonObject(with: data)) as? [Any] else {
            throw CodexBarUsageError.unrecognizedFormat
        }
        let usages = elements.compactMap(providerUsage)
        if !elements.isEmpty && usages.isEmpty {
            throw CodexBarUsageError.noKnownProvider
        }
        return usages
    }

    /// The Claude and Codex entries that carry an `error` object and no usage. Only the presence of
    /// the error is read: its text may hold account details and is never decoded. Unreadable output
    /// gives an empty list.
    public static func failedProviders(_ data: Data) -> [UsageProvider] {
        let elements = (try? JSONSerialization.jsonObject(with: data)) as? [Any] ?? []
        return elements.compactMap { element in
            guard let object = element as? [String: Any],
                  let name = object["provider"] as? String,
                  object["error"] is [String: Any],
                  !(object["usage"] is [String: Any]) else { return nil }
            let provider = UsageProvider(name: name)
            return provider == .claude || provider == .codex ? provider : nil
        }
    }

    /// One element, or nil when it is not an object, has no provider, has no usage object, or
    /// names a provider Agentic does not show.
    private static func providerUsage(_ element: Any) -> ProviderUsage? {
        guard let object = element as? [String: Any],
              let name = object["provider"] as? String,
              let usage = object["usage"] as? [String: Any] else { return nil }
        let provider = UsageProvider(name: name)
        guard provider == .claude || provider == .codex else { return nil }
        let pace = object["pace"] as? [String: Any]
        return ProviderUsage(
            provider: provider,
            session: window(usage["primary"]),
            weekly: window(usage["secondary"]),
            extraWindows: extraWindows(usage["extraRateWindows"]),
            sessionPace: paceValue(pace?["primary"]),
            weeklyPace: paceValue(pace?["secondary"]),
            isExact: usage["dataConfidence"] as? String == "exact",
            updatedAt: date(usage["updatedAt"])
        )
    }

    /// A window needs its percentage, reset date and length; otherwise it is nil.
    private static func window(_ value: Any?) -> UsageWindow? {
        guard let object = value as? [String: Any],
              let usedPercent = number(object["usedPercent"]),
              let resetsAt = date(object["resetsAt"]),
              let minutes = number(object["windowMinutes"]),
              let windowMinutes = Int(exactly: minutes) else { return nil }
        return UsageWindow(usedPercent: usedPercent, resetsAt: resetsAt, windowMinutes: windowMinutes)
    }

    /// A pace needs its delta and its will-last flag; a pace missing either is nil, never guessed.
    private static func paceValue(_ value: Any?) -> UsagePace? {
        guard let object = value as? [String: Any],
              let delta = number(object["deltaPercent"]),
              let willLast = flag(object["willLastToReset"]) else { return nil }
        return UsagePace(
            deltaPercent: delta,
            expectedUsedPercent: number(object["expectedUsedPercent"]),
            willLastToReset: willLast,
            etaSeconds: number(object["etaSeconds"])
        )
    }

    /// Extra windows with a title and a readable window; the others are skipped.
    private static func extraWindows(_ value: Any?) -> [ExtraUsageWindow] {
        (value as? [Any] ?? []).compactMap { element in
            guard let object = element as? [String: Any],
                  let title = object["title"] as? String,
                  let parsed = window(object["window"]) else { return nil }
            return ExtraUsageWindow(title: title, window: parsed)
        }
    }

    /// An ISO-8601 UTC date, with or without fractional seconds; nil for anything else.
    private static func date(_ value: Any?) -> Date? {
        guard let text = value as? String else { return nil }
        if let plain = ISO8601DateFormatter().date(from: text) {
            return plain
        }
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return fractional.date(from: text)
    }

    /// A JSON number (never a boolean) as a Double.
    private static func number(_ value: Any?) -> Double? {
        guard let number = value as? NSNumber, !isBoolean(number) else { return nil }
        return number.doubleValue
    }

    /// A JSON boolean (never a number).
    private static func flag(_ value: Any?) -> Bool? {
        guard let number = value as? NSNumber, isBoolean(number) else { return nil }
        return number.boolValue
    }

    private static func isBoolean(_ number: NSNumber) -> Bool {
        CFGetTypeID(number) == CFBooleanGetTypeID()
    }
}
