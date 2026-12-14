import Foundation
import AgenticCore

private let start = Date(timeIntervalSince1970: 10_000)
private let usage = ProviderUsage(
    session: UsageWindow(usedPercent: 9, resetsAt: nil, windowMinutes: 300), weekly: nil, extraWindows: [], isExact: true)

private func at(_ seconds: TimeInterval) -> Date {
    start.addingTimeInterval(seconds)
}

private func reading(_ results: [Result<ProviderUsage, CodexBarUsageError>]) -> UsageReading {
    var reading = UsageReading()
    for result in results {
        reading.start(now: start)
        reading.finish(result, now: start)
    }
    return reading
}

func usageReadingChecks() -> [Outcome] {
    var running = reading([.success(usage)])
    running.start(now: start)
    let good = reading([.success(usage)])
    let failed = reading([.success(usage), .failure(.timedOut)])
    let failedTwice = reading([.failure(.timedOut), .failure(.timedOut)])
    let failedOften = reading(Array(repeating: .failure(.providerFailed), count: 50))
    let recovered = reading([.failure(.timedOut), .success(usage)])
    let readings: [UsageProvider: UsageReading] = [.claude: failed, .codex: failedOften, .antigravity: UsageReading()]
    func rows(_ providers: [UsageProvider]) -> [UsageProvider] {
        UsageReading.rows(providers) { readings[$0] ?? UsageReading() }
    }
    return [
        expectEqual("usage rows: a failed provider with no values has no row, unlike one with values or still loading",
                    rows([.claude, .codex, .antigravity]), [.claude, .antigravity]),
        expectEqual("usage rows: when nothing can be shown the failed ones say why", rows([.codex]), [.codex]),
        expectEqual("usage rows: a provider turned off has no row", rows([.claude]), [.claude]),
        expect("usage reading: the first one is due", UsageReading().isDue(.timer, now: start)),
        expect("usage reading: never due while running, even from the button", !running.isDue(.button, now: at(9_000))),
        expect("usage reading: values stay while a new read runs", running.usage == usage),
        expect("usage reading: the timer waits 300 seconds", !good.isDue(.timer, now: at(299))),
        expect("usage reading: the timer reads after 300 seconds", good.isDue(.timer, now: at(300))),
        expect("usage reading: the panel waits 60 seconds", !good.isDue(.panelOpened, now: at(59))),
        expect("usage reading: the panel reads after 60 seconds", good.isDue(.panelOpened, now: at(60))),
        expect("usage reading: the button waits 30 seconds", !good.isDue(.button, now: at(29))),
        expect("usage reading: the button reads after 30 seconds", good.isDue(.button, now: at(30))),
        expect("usage reading: a last start in the future is not due", !good.isDue(.timer, now: at(-5))),
        expect("usage reading: a failure keeps the last good values", failed.usage == usage && failed.failure == .timedOut),
        expect("usage reading: a failure is retried after 60 seconds",
               !failed.isDue(.timer, now: at(59)) && failed.isDue(.timer, now: at(60))),
        expect("usage reading: the second failure waits 120 seconds",
               !failedTwice.isDue(.timer, now: at(119)) && failedTwice.isDue(.timer, now: at(120))),
        expect("usage reading: repeated failures never wait more than 300 seconds",
               !failedOften.isDue(.timer, now: at(299)) && failedOften.isDue(.timer, now: at(300))),
        expect("usage reading: a success clears the failure and its retry",
               recovered.failure == nil && !recovered.isDue(.timer, now: at(299))),
        expectEqual("usage reading: fresh values show no age", good.ageToShow(now: at(600)), nil),
        expectEqual("usage reading: values behind a failure show their age", failed.ageToShow(now: at(120)), 120),
        expectEqual("usage reading: old values show their age", good.ageToShow(now: at(901)), 901),
        expectEqual("usage reading: nothing read has no age", failedTwice.ageToShow(now: at(901)), nil),
    ]
}

func usagePaceChecks() -> [Outcome] {
    let hour: TimeInterval = 3_600
    func late(_ used: Double, resetIn: TimeInterval?, minutes: Int) -> Bool {
        UsageWindow(usedPercent: used, resetsAt: resetIn.map(at), windowMinutes: minutes).runsOutBeforeReset(now: start)
    }
    return [
        expect("usage pace: 20% after one day of seven runs out early", late(20, resetIn: 144 * hour, minutes: 10_080)),
        expect("usage pace: 20% after four hours of seven days runs out early", late(20, resetIn: 164 * hour, minutes: 10_080)),
        expect("usage pace: 10% after four of five hours lasts", !late(10, resetIn: hour, minutes: 300)),
        expect("usage pace: exactly on pace lasts", !late(50, resetIn: 2.5 * hour, minutes: 300)),
        expect("usage pace: the first few percent never warn", !late(4, resetIn: 5 * hour - 60, minutes: 300)),
        expect("usage pace: a spent window warns until its reset", late(100, resetIn: 60, minutes: 300)),
        expect("usage pace: a window already reset does not warn", !late(100, resetIn: -60, minutes: 300)),
        expect("usage pace: a window with no reset does not warn", !late(50, resetIn: nil, minutes: 300)),
    ]
}
