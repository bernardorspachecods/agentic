import Foundation
import AgenticCore

/// `TaskPrompt.text` for a task started through `bkf`: the title, body, extra text, source, the other role and the mode
/// prefix, and nothing about where to work or how to signal (no folder, no command, no signals).
func taskPromptChecks() -> [Outcome] {
    let claude = try? RoleChoice(agent: .claude, model: "opus", effort: "high")
    let codex = try? RoleChoice(agent: .codex, model: "gpt-6-luna", effort: "high")
    let text = TaskPrompt.text(
        title: "Fix login", body: "First line.\n\nSecond line.",
        source: "backlog:plans/backlog.md#Login", other: codex
    )
    var outcomes = [Outcome]()
    outcomes.append(expect("task prompt: the title is the first line", text.hasPrefix("Task: Fix login\n\n")))
    outcomes.append(expect("task prompt: the body follows the title", text.contains("\n\nFirst line.\n\nSecond line.\n\n")))
    outcomes.append(expect("task prompt: the source is named", text.contains("\n\nSource: backlog:plans/backlog.md#Login\n\n")))
    outcomes.append(expectEqual("task prompt: the body is trimmed",
                                TaskPrompt.text(title: "T", body: "  x  ", source: nil, other: nil),
                                "Task: T\n\nx\n\nReview: no separate review was requested.\n"))
    outcomes.append(expectEqual("task prompt: a body that only repeats the title is left out",
                                TaskPrompt.text(title: "Open a dev session", body: " Open a dev session \n", source: nil, other: nil),
                                "Task: Open a dev session\n\nReview: no separate review was requested.\n"))
    outcomes.append(expectEqual("task prompt: a body's first line that repeats the title is left out",
                                TaskPrompt.text(title: "T", body: "T\n\nMore detail.", source: nil, other: nil),
                                "Task: T\n\nMore detail.\n\nReview: no separate review was requested.\n"))
    outcomes.append(expectEqual("task prompt: a body that only starts like the title is kept",
                                TaskPrompt.text(title: "T", body: "T and more", source: nil, other: nil),
                                "Task: T\n\nT and more\n\nReview: no separate review was requested.\n"))
    outcomes.append(expectEqual("task prompt: no other model says no separate review",
                                TaskPrompt.text(title: "T", body: "", source: nil, sessionRole: .reviewer, other: nil),
                                "Task: T\n\nReview: no separate review was requested.\n"))
    outcomes.append(expectEqual("task prompt: an implementing session names its independent reviewer",
                                TaskPrompt.text(title: "T", body: "", source: nil, sessionRole: .implementer, other: codex),
                                "Task: T\n\nReviewer: Codex gpt-6-luna (high), independent of this session.\n"))
    outcomes.append(expectEqual("task prompt: a reviewing session names the implementer it sends the work to",
                                TaskPrompt.text(title: "T", body: "", source: nil, sessionRole: .reviewer, other: claude),
                                "Task: T\n\nYou are the reviewer. Implementer: Claude opus (high): "
                                    + "send the implementation to it and review its result.\n"))
    let extra = TaskPrompt.text(title: "T", body: "B", source: nil, other: nil, extraText: "  Extra line.  ")
    outcomes.append(expectEqual("task prompt: extra text follows the body, trimmed",
                                extra,
                                "Task: T\n\nB\n\nExtra line.\n\nReview: no separate review was requested.\n"))
    outcomes.append(expectEqual("task prompt: extra text follows the title when there is no body",
                                TaskPrompt.text(title: "T", body: "", source: nil, other: nil, extraText: "Extra"),
                                "Task: T\n\nExtra\n\nReview: no separate review was requested.\n"))
    outcomes.append(expectEqual("task prompt: blank extra text adds nothing",
                                TaskPrompt.text(title: "T", body: "B", source: nil, other: nil, extraText: " \n\t "),
                                TaskPrompt.text(title: "T", body: "B", source: nil, other: nil)))
    outcomes.append(expectEqual("task prompt: free adds no prefix",
                                TaskPrompt.text(title: "T", body: "", source: nil, other: nil, mode: .free),
                                "Task: T\n\nReview: no separate review was requested.\n"))
    outcomes.append(expect("task prompt: implement starts with w:",
                           TaskPrompt.text(title: "T", body: "", source: nil, mode: .implement).hasPrefix("w: Task: T\n\n")))
    outcomes.append(expect("task prompt: talk starts with t:",
                           TaskPrompt.text(title: "T", body: "", source: nil, mode: .talk).hasPrefix("t: Task: T\n\n")))
    let imagePaths = ["/work/a.png", "/work/b.png"]
    outcomes.append(expectEqual("task prompt: image paths are listed after the extra text, before the source",
                                TaskPrompt.text(title: "T", body: "B", source: "S", other: nil, extraText: "E", images: imagePaths),
                                "Task: T\n\nB\n\nE\n\nImages (open each file to see it):\n- /work/a.png\n- /work/b.png\n\n"
                                    + "Source: S\n\nReview: no separate review was requested.\n"))
    outcomes.append(expectEqual("task prompt: no images adds no section",
                                TaskPrompt.text(title: "T", body: "B", source: nil, other: nil, images: []),
                                TaskPrompt.text(title: "T", body: "B", source: nil, other: nil)))
    outcomes.append(expectEqual("task mode: each mode's prefix",
                                TaskMode.allCases.map(\.promptPrefix), ["", "w: ", "t: "]))
    return outcomes
}
