import Foundation

public enum UsageParser {
    public static func parse(_ data: Data, provider: UsageProvider) -> Result<ProviderUsage, CodexBarUsageError> {
        guard let elements = (try? JSONSerialization.jsonObject(with: data)) as? [Any] else {
            return .failure(.unrecognizedFormat)
        }
        let entries = elements
            .compactMap { $0 as? [String: Any] }
            .filter { $0["provider"] as? String == provider.rawValue }
        if let usage = entries.lazy.compactMap({ $0["usage"] as? [String: Any] }).first {
            return providerUsage(usage, provider: provider)
        }
        if entries.contains(where: { $0["error"] is [String: Any] }) {
            return .failure(.providerFailed)
        }
        return .failure(entries.isEmpty ? .notConfigured : .unrecognizedFormat)
    }

    private static func providerUsage(
        _ usage: [String: Any], provider: UsageProvider
    ) -> Result<ProviderUsage, CodexBarUsageError> {
        let extras = extraWindows(usage["extraRateWindows"])
        let gemini = extras.filter { $0.title.hasPrefix(antigravityRowTitlePrefix) }
        let rowWindows = provider == .antigravity
            ? gemini.map(\.window)
            : ["primary", "secondary", "tertiary"].compactMap { window(usage[$0]) }
        let session = rowWindows.first { $0.windowMinutes == UsageWindow.sessionMinutes }
        let weekly = rowWindows.first { $0.windowMinutes == UsageWindow.weeklyMinutes }
        guard session != nil || weekly != nil else { return .failure(.unrecognizedFormat) }
        return .success(ProviderUsage(
            session: session,
            weekly: weekly,
            extraWindows: provider == .antigravity ? extras.filter { !gemini.contains($0) } : extras,
            isExact: usage["dataConfidence"] as? String == "exact"
        ))
    }

    // ext: CodexBar fills Antigravity's primary and secondary in no fixed order; only the extra windows name their model.
    private static let antigravityRowTitlePrefix = "Gemini"

    private static func window(_ value: Any?) -> UsageWindow? {
        guard let object = value as? [String: Any],
              let usedPercent = number(object["usedPercent"]),
              let minutes = number(object["windowMinutes"]),
              let windowMinutes = Int(exactly: minutes) else { return nil }
        return UsageWindow(usedPercent: usedPercent, resetsAt: date(object["resetsAt"]), windowMinutes: windowMinutes)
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
        guard let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID() else { return nil }
        return number.doubleValue
    }
}
