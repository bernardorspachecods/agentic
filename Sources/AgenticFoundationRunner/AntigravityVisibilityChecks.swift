import AgenticCore

func antigravityVisibilityChecks() -> [Outcome] {
    var visibility = UsageVisibility(storedClaude: true, storedCodex: false, storedAntigravity: true)
    visibility.set(.claude, shown: false)
    return [
        expectEqual("antigravity: off by default",
                    UsageVisibility(storedClaude: nil, storedCodex: nil).providers, [.claude]),
        expectEqual("antigravity: it can be the only one shown", visibility.providers, [.antigravity]),
        expect("antigravity: the last one shown cannot change", !visibility.canChange(.antigravity)),
    ]
}
