import Foundation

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

    public static func failedProviders(_ data: Data) -> [UsageProvider] {
        let elements = (try? JSONSerialization.jsonObject(with: data)) as? [Any] ?? []
        return elements.compactMap { element in
            guard let object = element as? [String: Any],
                  let name = object["provider"] as? String,
                  object["error"] is [String: Any],
                  !(object["usage"] is [String: Any]) else { return nil }
            let provider = UsageProvider(name: name)
            return UsageProvider.known.contains(provider) ? provider : nil
        }
    }

    private static func providerUsage(_ element: Any) -> ProviderUsage? {
        guard let object = element as? [String: Any],
              let name = object["provider"] as? String,
              let usage = object["usage"] as? [String: Any] else { return nil }
        let provider = UsageProvider(name: name)
        guard UsageProvider.known.contains(provider) else { return nil }
        let pace = object["pace"] as? [String: Any]
        let extras = extraWindows(usage["extraRateWindows"])
        return ProviderUsage(
            provider: provider,
            session: window(usage["primary"]),
            weekly: provider == .antigravity ? antigravityWeekly(extras) : window(usage["secondary"]),
            extraWindows: extras,
            sessionPace: paceValue(pace?["primary"]),
            weeklyPace: paceValue(pace?["secondary"]),
            isExact: usage["dataConfidence"] as? String == "exact",
            updatedAt: date(usage["updatedAt"])
        )
    }

    private static func window(_ value: Any?) -> UsageWindow? {
        guard let object = value as? [String: Any],
              let usedPercent = number(object["usedPercent"]),
              let resetsAt = date(object["resetsAt"]),
              let minutes = number(object["windowMinutes"]),
              let windowMinutes = Int(exactly: minutes) else { return nil }
        return UsageWindow(usedPercent: usedPercent, resetsAt: resetsAt, windowMinutes: windowMinutes)
    }

    // ext: CodexBar gives Antigravity's Gemini weekly limit only as an extra window.
    static let antigravityWeeklyTitle = "Gemini weekly"

    private static func antigravityWeekly(_ extras: [ExtraUsageWindow]) -> UsageWindow? {
        extras.first { $0.title == antigravityWeeklyTitle }?.window
    }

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

    private static func extraWindows(_ value: Any?) -> [ExtraUsageWindow] {
        (value as? [Any] ?? []).compactMap { element in
            guard let object = element as? [String: Any],
                  let title = object["title"] as? String,
                  let parsed = window(object["window"]) else { return nil }
            return ExtraUsageWindow(title: title, window: parsed)
        }
    }

    private static func date(_ value: Any?) -> Date? {
        guard let text = value as? String else { return nil }
        if let plain = ISO8601DateFormatter().date(from: text) {
            return plain
        }
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return fractional.date(from: text)
    }

    private static func number(_ value: Any?) -> Double? {
        guard let number = value as? NSNumber, !isBoolean(number) else { return nil }
        return number.doubleValue
    }

    private static func flag(_ value: Any?) -> Bool? {
        guard let number = value as? NSNumber, isBoolean(number) else { return nil }
        return number.boolValue
    }

    private static func isBoolean(_ number: NSNumber) -> Bool {
        CFGetTypeID(number) == CFBooleanGetTypeID()
    }
}
