import Foundation
import AgenticCore

/// `TaskPrompt.text` for a task started through `bkf`: the title, body, source and reviewer, and nothing
/// about where to work or how to signal (no folder, no command, no signals).
func taskPromptChecks() -> [Outcome] {
    let text = TaskPrompt.text(
        title: "Fix login", body: "First line.\n\nSecond line.",
        source: "backlog:plans/backlog.md#Login", reviewer: "Ana"
    )
    var outcomes = [Outcome]()
    outcomes.append(expect("task prompt: the title is the first line", text.hasPrefix("Task: Fix login\n\n")))
    outcomes.append(expect("task prompt: the first character is not #", text.first != "#"))
    outcomes.append(expect("task prompt: the body is included", text.contains("First line.\n\nSecond line.")))
    outcomes.append(expect("task prompt: the source is included", text.contains("Source: backlog:plans/backlog.md#Login")))
    outcomes.append(expect("task prompt: the reviewer is included", text.contains("Reviewer: Ana.")))
    outcomes.append(expect("task prompt: no folder or worktree is named",
                           !text.contains("worktree") && !text.contains("Where to work") && !text.contains("folder")))
    outcomes.append(expect("task prompt: no command or signal is named",
                           !text.contains("`") && !text.contains("--note") && !text.contains("already in the environment")))
    outcomes.append(expect("task prompt: ends with one newline", text.hasSuffix("Reviewer: Ana.\n")))
    outcomes.append(expectEqual("task prompt: a blank body, no source and no reviewer give the two-part text",
                                TaskPrompt.text(title: "Fix login", body: "  \n ", source: nil, reviewer: ""),
                                "Task: Fix login\n\nReview: no separate review was requested.\n"))
    outcomes.append(expectEqual("task prompt: an empty source adds no line for it",
                                TaskPrompt.text(title: "T", body: "x", source: "", reviewer: "").contains("Source:"), false))
    outcomes.append(expectEqual("task prompt: the body is trimmed",
                                TaskPrompt.text(title: "T", body: "  x  ", source: nil, reviewer: "Ana"),
                                "Task: T\n\nx\n\nReviewer: Ana.\n"))
    outcomes.append(expectEqual("task prompt: free adds no prefix",
                                TaskPrompt.text(title: "T", body: "", source: nil, reviewer: "", mode: .free),
                                "Task: T\n\nReview: no separate review was requested.\n"))
    outcomes.append(expectEqual("task prompt: implement starts with w:",
                                TaskPrompt.text(title: "T", body: "", source: nil, reviewer: "", mode: .implement),
                                "w: Task: T\n\nReview: no separate review was requested.\n"))
    outcomes.append(expectEqual("task prompt: talk starts with t:",
                                TaskPrompt.text(title: "T", body: "", source: nil, reviewer: "", mode: .talk),
                                "t: Task: T\n\nReview: no separate review was requested.\n"))
    outcomes.append(expectEqual("task prompt: the mode defaults to free",
                                TaskPrompt.text(title: "T", body: "", source: nil, reviewer: ""),
                                TaskPrompt.text(title: "T", body: "", source: nil, reviewer: "", mode: .free)))
    outcomes.append(expectEqual("task mode: each mode's prefix",
                                TaskMode.allCases.map(\.promptPrefix), ["", "w: ", "t: "]))
    let defaultMode = try? TaskLaunchOptions(implementer: .claude, model: "opus", effort: "high", reviewer: "").mode
    let keptMode = try? TaskLaunchOptions(implementer: .claude, model: "opus", effort: "high", reviewer: "", mode: .talk).mode
    outcomes.append(expectEqual("task launch options: the mode defaults to free and is kept",
                                [defaultMode, keptMode], [.free, .talk]))
    return outcomes
}
