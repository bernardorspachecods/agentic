import Foundation
import AgenticCore

/// The title rule: trimmed, whitespace runs as one space, at most 120 characters, blank refused.
func taskTitleChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    outcomes.append(expectEqual("title: trims and joins a line break and a tab",
                                (try? TaskTitle.clean("  Fix   the\n\tlogin  ")) ?? "threw", "Fix the login"))
    outcomes.append(expectEqual("title: a CRLF is one space",
                                (try? TaskTitle.clean("a\r\nb")) ?? "threw", "a b"))
    let long = (try? TaskTitle.clean(String(repeating: "x", count: 130))) ?? ""
    outcomes.append(expectEqual("title: 130 characters are cut to 120", long.count, 120))
    let cut = (try? TaskTitle.clean(String(repeating: "x", count: 119) + " y")) ?? ""
    outcomes.append(expectEqual("title: a cut that would end in a space is trimmed",
                                cut, String(repeating: "x", count: 119)))
    for (name, raw) in [("empty", ""), ("spaces", "   "), ("line breaks", "\n\t\n")] {
        outcomes.append(expectError("title: \(name) is blank", TaskError.blankTitle) { try TaskTitle.clean(raw) })
    }
    let once = (try? TaskTitle.clean(" a  b ")) ?? ""
    outcomes.append(expectEqual("title: the rule is idempotent", (try? TaskTitle.clean(once)) ?? "", once))
    return outcomes
}

/// The title of a to-do made from selected text: markers removed, the first line with text, the title rule.
func taskSelectionTitleChecks() -> [Outcome] {
    let cases: [(String, String, String)] = [
        ("heading", "## Plan the release", "Plan the release"),
        ("bullet", "- buy milk", "buy milk"),
        ("star bullet", "* item", "item"),
        ("quote", "> quoted line", "quoted line"),
        ("numbered item", "1. first step", "first step"),
        ("two-digit number", "12. twelve", "twelve"),
        ("checkbox", "- [ ] task", "task"),
        ("checked box", "[x] done", "done"),
        ("leading blank lines", "\n\n  \n# Second\nbody", "Second"),
        ("heading with no text, then a heading", "#\n# Real", "Real"),
        ("first line of several", "Line one\nLine two", "Line one"),
        ("CRLF", "# Windows\r\nbody", "Windows"),
        ("emphasis star kept", "*emphasis*", "*emphasis*"),
        ("hash tag kept", "#tag", "#tag"),
        ("number without a dot kept", "2024 plan", "2024 plan"),
    ]
    var outcomes = cases.map { name, raw, expected in
        expectEqual("selection title: \(name)", TaskTitle.fromSelection(raw) ?? "nil", expected)
    }
    for (name, raw) in [("empty", ""), ("spaces", "   "), ("line breaks", "\n\t\n"), ("markers only", "- \n# \n> ")] {
        outcomes.append(expectEqual("selection title: \(name) has no title", TaskTitle.fromSelection(raw) ?? "nil", "nil"))
    }
    let long = TaskTitle.fromSelection(String(repeating: "x", count: 130)) ?? ""
    outcomes.append(expectEqual("selection title: a long line is cut to 120", long.count, 120))
    return outcomes
}
