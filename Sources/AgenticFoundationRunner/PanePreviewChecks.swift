import Foundation
import AgenticCore

/// `PanePreview.build`: trailing blank lines and spaces, the last N lines, blank lines inside the text, the width
/// text and its fallback, and the default line count.
func panePreviewChecks() -> [Outcome] {
    let trimmed = PanePreview.build(text: "a  \nb\t\n\n   \n\n", widthText: "80")
    let kept = PanePreview.build(text: "1\n2\n3\n4\n5\n", widthText: "80", maxLines: 3)
    let inside = PanePreview.build(text: "a\n\nb", widthText: "80")
    let widthFallback = PanePreview.build(text: "ab\nabcd\n", widthText: "wide")
    let negativeWidth = PanePreview.build(text: "ab\n", widthText: "-3")
    let empty = PanePreview.build(text: "", widthText: "")
    let many = (1...25).map(String.init).joined(separator: "\n")
    let defaults = PanePreview.build(text: many, widthText: "10")
    return [
        expectEqual("pane preview: trailing blank lines and spaces dropped", trimmed.lines, ["a", "b"]),
        expectEqual("pane preview: last lines kept", kept.lines, ["3", "4", "5"]),
        expectEqual("pane preview: blank lines inside kept", inside.lines, ["a", "", "b"]),
        expectEqual("pane preview: width text parsed", trimmed.width, 80),
        expectEqual("pane preview: width falls back to longest line", widthFallback.width, 4),
        expectEqual("pane preview: a negative width falls back", negativeWidth.width, 2),
        expectEqual("pane preview: empty capture", empty, PanePreview(lines: [], width: 0)),
        expectEqual("pane preview: default keeps 20 lines", PanePreview.defaultMaxLines, 20),
        expectEqual("pane preview: default line count applied", defaults.lines.count, 20),
        expectEqual("pane preview: default keeps the last line", defaults.lines.last, "25"),
    ] + inputBoxChecks()
}

/// `PanePreview.build` cuts Claude Code's input box: the `❯` line and the rule directly above it, and what follows.
private func inputBoxChecks() -> [Outcome] {
    let rule = String(repeating: "\u{2500}", count: 75)
    let labelled = String(repeating: "\u{2500}", count: 75) + " desmor-hub1 \u{2500}"
    let claudeBottom = [
        "\u{23FA} Agent \"u5b TS apps (Haiku)\" is waiting on its own background work \u{00B7} 1h 8m 30s",
        "",
        labelled,
        "\u{276F} ",
        rule,
        "  Opus 5.5  ctx:48%  5h:22%  7d:85%",
        "  \u{23F5}\u{23F5} auto mode on \u{00B7} 2 background tasks \u{00B7} \u{2193} to manage",
        "",
        "  \u{23FA} main",
        "  \u{25EF} general-purpose  Running final unit gate after edits                    1h 11m 57s",
    ].joined(separator: "\n")
    let sample = PanePreview.build(text: claudeBottom + "\n", widthText: "129")
    let table = "\u{250C}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{252C}\u{2500}\u{2500}\u{2510}\n"
        + "\u{2502} x \u{2502} y \u{2502}\n"
        + "\u{2514}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2500}\u{2534}\u{2500}\u{2500}\u{2518}\n"
        + "\u{276F} "
    let tableLines = PanePreview.build(text: table, widthText: "20").lines
    let noRule = PanePreview.build(text: "a\nb\n\u{276F} hi\nc", widthText: "80")
    let promptFirst = PanePreview.build(text: "\u{276F} only\nrest", widthText: "80")
    let shortRule = PanePreview.build(text: "a\n" + String(repeating: "\u{2500}", count: 9) + "\n\u{276F} x", widthText: "80")
    let lastPrompt = PanePreview.build(text: "\u{276F} old\n\(rule)\nmid\n\u{276F} new\n\(rule)", widthText: "80")
    let beforeLimit = PanePreview.build(
        text: "1\n2\n3\n4\n5\n\(rule)\n\u{276F} \n\(rule)\nstatus", widthText: "80", maxLines: 3)
    return [
        expectEqual("pane preview: the input box and what follows are cut",
                    sample.lines, ["\u{23FA} Agent \"u5b TS apps (Haiku)\" is waiting on its own background work \u{00B7} 1h 8m 30s"]),
        expectEqual("pane preview: a table border with joints above a prompt is kept",
                    tableLines.count, 4),
        expectEqual("pane preview: a table border's prompt line is kept", tableLines.last, "\u{276F}"),
        expectEqual("pane preview: a prompt with no rule above is not cut", noRule.lines, ["a", "b", "\u{276F} hi", "c"]),
        expectEqual("pane preview: a prompt on the first line is not cut", promptFirst.lines, ["\u{276F} only", "rest"]),
        expectEqual("pane preview: a rule shorter than ten horizontals is not a rule",
                    shortRule.lines, ["a", String(repeating: "\u{2500}", count: 9), "\u{276F} x"]),
        expectEqual("pane preview: only the last prompt line is used",
                    lastPrompt.lines, ["\u{276F} old", rule, "mid", "\u{276F} new", rule]),
        expectEqual("pane preview: the cut happens before the line limit", beforeLimit.lines, ["3", "4", "5"]),
    ]
}
