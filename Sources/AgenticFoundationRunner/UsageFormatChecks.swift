import Foundation
import AgenticCore

/// `UsageFormat`: whole percentages, the bar range, pace direction and size, and duration text.
func usageFormatChecks() throws -> [Outcome] {
    [
        expectEqual("usage format: percent rounds to a whole number", UsageFormat.percent(52.6), 53),
        expectEqual("usage format: percent rounds half away from zero", UsageFormat.percent(2.5), 3),
        expectEqual("usage format: percent keeps values above 100", UsageFormat.percent(140), 140),
        expectEqual("usage format: percent of NaN is 0", UsageFormat.percent(.nan), 0),
        expectEqual("usage format: percent of infinity is 0", UsageFormat.percent(.infinity), 0),
        expectEqual("usage format: percent of a huge value does not trap", UsageFormat.percent(1e300), 1_000_000_000_000),
        expectEqual("usage format: bar clamps above 100", UsageFormat.barValue(140), 100),
        expectEqual("usage format: bar clamps below 0", UsageFormat.barValue(-4), 0),
        expectEqual("usage format: bar keeps 53", UsageFormat.barValue(53), 53),
        expectEqual("usage format: bar of NaN is 0", UsageFormat.barValue(.nan), 0),
        expectEqual("usage format: pace size of 31.4 is 31", UsageFormat.paceSize(31.4), 31),
        expectEqual("usage format: pace size of -15.6 is 16", UsageFormat.paceSize(-15.6), 16),
        expectEqual("usage format: pace size of 0.3 is 0", UsageFormat.paceSize(0.3), 0),
        expectEqual("usage format: 31 points above is above", UsageFormat.paceDirection(31), .above),
        expectEqual("usage format: -16 is below", UsageFormat.paceDirection(-16), .below),
        expectEqual("usage format: 0.4 rounds to on pace", UsageFormat.paceDirection(0.4), .onPace),
        expectEqual("usage format: -0.4 rounds to on pace", UsageFormat.paceDirection(-0.4), .onPace),
        expectEqual("usage format: exactly 0 is on pace", UsageFormat.paceDirection(0), .onPace),
        expectEqual("usage format: 0.6 is above", UsageFormat.paceDirection(0.6), .above),
        expectEqual("usage format: zero seconds", UsageFormat.duration(seconds: 0), "0 min"),
        expectEqual("usage format: negative seconds", UsageFormat.duration(seconds: -90), "0 min"),
        expectEqual("usage format: NaN seconds", UsageFormat.duration(seconds: .nan), "0 min"),
        expectEqual("usage format: under a minute", UsageFormat.duration(seconds: 59.9), "less than 1 min"),
        expectEqual("usage format: exactly a minute", UsageFormat.duration(seconds: 60), "1 min"),
        expectEqual("usage format: 45 minutes", UsageFormat.duration(seconds: 45 * 60), "45 min"),
        expectEqual("usage format: exactly one hour", UsageFormat.duration(seconds: 3600), "1 h"),
        expectEqual("usage format: hours and minutes", UsageFormat.duration(seconds: 3 * 3600 + 20 * 60), "3 h 20 min"),
        expectEqual("usage format: 23 h 59 min stays in hours",
                    UsageFormat.duration(seconds: 23 * 3600 + 59 * 60), "23 h 59 min"),
        expectEqual("usage format: exactly one day", UsageFormat.duration(seconds: 86_400), "1 d"),
        expectEqual("usage format: one day and eight hours", UsageFormat.duration(seconds: 115_200), "1 d 8 h"),
        expectEqual("usage format: days and minutes drop the minutes",
                    UsageFormat.duration(seconds: 86_400 + 30 * 60), "1 d"),
        expectEqual("usage format: a very large value", UsageFormat.duration(seconds: 1e11), "1157407 d 9 h"),
        expectEqual("usage format: beyond the limit", UsageFormat.duration(seconds: 1e12), "a very long time"),
        expectEqual("usage format: infinity", UsageFormat.duration(seconds: .infinity), "a very long time"),
    ]
}
