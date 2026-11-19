import Foundation
import AgenticCore

/// `UsageThrottle.isDue`: every rule, with the clock passed in so no check waits.
func usageThrottleChecks() throws -> [Outcome] {
    let throttle = UsageThrottle()
    let start = Date(timeIntervalSince1970: 10_000)
    func due(running: Bool = false, last: Date? = start, after seconds: TimeInterval, manual: Bool = false) -> Bool {
        throttle.isDue(running: running, lastStart: last, now: start.addingTimeInterval(seconds), manual: manual)
    }
    return [
        expectEqual("usage throttle: default minimum interval is 300 seconds", throttle.minimumInterval, 300),
        expectEqual("usage throttle: default manual quiet interval is 30 seconds", throttle.manualQuietInterval, 30),
        expect("usage throttle: the first refresh is due",
               throttle.isDue(running: false, lastStart: nil, now: start, manual: false), "not due"),
        expect("usage throttle: never due while running", !due(running: true, after: 1000), "due while running"),
        expect("usage throttle: never due while running, even manually",
               !due(running: true, after: 1000, manual: true), "manual due while running"),
        expect("usage throttle: not due 299 seconds after the last start", !due(after: 299), "due at 299 seconds"),
        expect("usage throttle: due 300 seconds after the last start", due(after: 300), "not due at 300 seconds"),
        expect("usage throttle: manual is not due at 30 seconds", !due(after: 30, manual: true), "due at 30 seconds"),
        expect("usage throttle: manual is due after 31 seconds", due(after: 31, manual: true), "not due at 31 seconds"),
        expect("usage throttle: manual is due after the minimum interval too", due(after: 900, manual: true),
               "not due at 900 seconds"),
        expect("usage throttle: manual within 10 seconds is refused", !due(after: 10, manual: true), "due at 10 seconds"),
        expect("usage throttle: a last start in the future is not due", !due(after: -5), "due with a future last start"),
        expect("usage throttle: no last start with a manual request is due",
               throttle.isDue(running: false, lastStart: nil, now: start, manual: true), "not due"),
    ]
}
