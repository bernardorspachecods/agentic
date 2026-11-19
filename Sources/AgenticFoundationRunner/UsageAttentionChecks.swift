import Foundation
import AgenticCore

/// `UsageSnapshot.needsAttention` and `ProviderUsage.hasWindowThatWillNotLast`: the menu bar's
/// attention state, defined once in Core.
func usageAttentionChecks() throws -> [Outcome] {
    let reset = Date(timeIntervalSince1970: 100_000)
    func window() -> UsageWindow {
        UsageWindow(usedPercent: 40, resetsAt: reset, windowMinutes: 300)
    }
    func pace(lasts: Bool) -> UsagePace {
        UsagePace(deltaPercent: lasts ? -5 : 30, expectedUsedPercent: 20, willLastToReset: lasts,
                  etaSeconds: lasts ? nil : 3600)
    }
    func provider(
        _ name: UsageProvider,
        sessionPace: UsagePace? = nil,
        weeklyPace: UsagePace? = nil
    ) -> ProviderUsage {
        ProviderUsage(provider: name, session: window(), weekly: window(), extraWindows: [],
                      sessionPace: sessionPace, weeklyPace: weeklyPace, isExact: true, updatedAt: nil)
    }
    func snapshot(_ providers: ProviderUsage...) -> UsageSnapshot {
        UsageSnapshot(providers: providers, fetchedAt: reset)
    }

    return [
        expect("usage attention: a window without pace does not need attention",
               !provider(.claude).hasWindowThatWillNotLast && !snapshot(provider(.claude)).needsAttention,
               "a window without pace needs attention"),
        expect("usage attention: a pace that lasts does not need attention",
               !provider(.claude, sessionPace: pace(lasts: true), weeklyPace: pace(lasts: true)).hasWindowThatWillNotLast,
               "a lasting pace needs attention"),
        expect("usage attention: a session window that will not last needs attention",
               provider(.claude, sessionPace: pace(lasts: false)).hasWindowThatWillNotLast,
               "a session pace that will not last is not seen"),
        expect("usage attention: a weekly window that will not last needs attention",
               snapshot(provider(.codex, weeklyPace: pace(lasts: false))).needsAttention,
               "a weekly pace that will not last is not seen"),
        expect("usage attention: one provider among two is enough",
               snapshot(provider(.claude, sessionPace: pace(lasts: true)),
                        provider(.codex, sessionPace: pace(lasts: false))).needsAttention,
               "the second provider's pace is not seen"),
        expect("usage attention: an empty snapshot does not need attention",
               !snapshot().needsAttention, "an empty snapshot needs attention"),
    ]
}
