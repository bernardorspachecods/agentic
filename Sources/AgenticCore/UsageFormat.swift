import Foundation

public enum ResetForm: Equatable, Sendable {
    case now
    case sameDay
    case otherDay

    public init(secondsUntilReset: Double, isSameDay: Bool) {
        if secondsUntilReset.isNaN || secondsUntilReset <= 0 {
            self = .now
        } else {
            self = isSameDay ? .sameDay : .otherDay
        }
    }
}

public enum UsageFormat {
    static let longestShownDuration: Double = 1e12

    public static func percent(_ value: Double) -> Int {
        guard value.isFinite else { return 0 }
        return Int(min(max(value.rounded(), -1e12), 1e12))
    }

    public static func barValue(_ usedPercent: Double) -> Double {
        guard !usedPercent.isNaN else { return 0 }
        return min(max(usedPercent, 0), 100)
    }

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
