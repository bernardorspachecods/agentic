import Foundation

/// Which reset line a window shows: "Resets now" when the reset time has passed, the time of day
/// when the reset is on the same calendar day, otherwise the weekday and date.
public enum ResetForm: Equatable, Sendable {
    case now
    case sameDay
    case otherDay

    /// A reset that is not in the future (or whose time is not a number) is `now`. Otherwise the
    /// form depends only on whether the reset falls on the same calendar day as now.
    public init(secondsUntilReset: Double, isSameDay: Bool) {
        if secondsUntilReset.isNaN || secondsUntilReset <= 0 {
            self = .now
        } else {
            self = isSameDay ? .sameDay : .otherDay
        }
    }
}

/// The one definition of how usage numbers are shown as values: whole percentages, the bar's
/// range and the length of a duration. Pure, so the runner checks it.
public enum UsageFormat {
    /// Durations at or beyond this many seconds are shown as "a very long time" (about 31,000 years).
    static let longestShownDuration: Double = 1e12

    /// A percentage rounded to a whole number. Values outside 0...100 are kept; only the bar clamps.
    public static func percent(_ value: Double) -> Int {
        guard value.isFinite else { return 0 }
        return Int(min(max(value.rounded(), -1e12), 1e12))
    }

    /// The bar's value: the percentage clamped to 0...100. NaN is shown as 0.
    public static func barValue(_ usedPercent: Double) -> Double {
        guard !usedPercent.isNaN else { return 0 }
        return min(max(usedPercent, 0), 100)
    }

    /// A duration as "less than 1 min", "45 min", "3 h", "3 h 20 min", "1 d" or "1 d 8 h".
    /// The reset line uses this text.
    /// Negative or NaN values are shown as "0 min"; values beyond `longestShownDuration` as
    /// "a very long time".
    public static func duration(seconds: Double) -> String {
        guard !seconds.isNaN, seconds > 0 else { return "0 min" }
        guard seconds < longestShownDuration else { return "a very long time" }
        let minutes = Int(seconds / 60)
        if minutes < 1 { return "less than 1 min" }
        if minutes < 60 { return "\(minutes) min" }
        let hours = minutes / 60
        if hours < 24 {
            let rest = minutes % 60
            return rest == 0 ? "\(hours) h" : "\(hours) h \(rest) min"
        }
        let days = hours / 24
        let restHours = hours % 24
        return restHours == 0 ? "\(days) d" : "\(days) d \(restHours) h"
    }
}
