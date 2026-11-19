import Foundation

/// Which way a window's pace points, after rounding to whole percentage points.
public enum PaceDirection: Equatable, Sendable {
    /// More is spent than expected by now.
    case above
    /// Less is spent than expected by now.
    case below
    /// Spent as expected, after rounding.
    case onPace
}

/// The one definition of how usage numbers are shown as values: whole percentages, the bar's
/// range, the pace direction and the length of a duration. Pure, so the runner checks it.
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

    /// The size of a pace in whole percentage points, always positive: `abs(deltaPercent)` rounded.
    public static func paceSize(_ deltaPercent: Double) -> Int {
        percent(abs(deltaPercent))
    }

    /// The direction of a pace. A delta that rounds to 0 is on pace, so no caption says "above"
    /// or "below" for a difference of less than half a point.
    public static func paceDirection(_ deltaPercent: Double) -> PaceDirection {
        let rounded = deltaPercent.rounded()
        if rounded > 0 { return .above }
        if rounded < 0 { return .below }
        return .onPace
    }

    /// A duration as "less than 1 min", "45 min", "3 h", "3 h 20 min", "1 d" or "1 d 8 h".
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
