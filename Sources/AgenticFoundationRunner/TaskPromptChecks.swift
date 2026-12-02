import Foundation
import AgenticCore

func taskPromptChecks() -> [Outcome] {
    let claude = try? RoleChoice(agent: .claude, model: "opus", effort: "high")
    let codex = try? RoleChoice(agent: .codex, model: "gpt-6-luna", effort: "high")
    let text = TaskPrompt.text(
        title: "Fix login", body: "First line.\n\nSecond line.",
        other: codex
    )
    var outcomes = [Outcome]()
    outcomes.append(expect("task prompt: the title is the first line", text.hasPrefix("Fix login\n\n")))
    outcomes.append(expect("task prompt: the body follows the title", text.contains("\n\nFirst line.\n\nSecond line.\n\n")))
    outcomes.append(expect("task prompt: no Source line", !text.contains("Source:")))
    outcomes.append(expectEqual("task prompt: the body is trimmed",
                                TaskPrompt.text(title: "T", body: "  x  ", other: nil),
                                "T\n\nx\n\nReview: no separate review was requested.\n"))
    outcomes.append(expectEqual("task prompt: a body that only repeats the title is left out",
                                TaskPrompt.text(title: "Open a dev session", body: " Open a dev session \n", other: nil),
                                "Open a dev session\n\nReview: no separate review was requested.\n"))
    outcomes.append(expectEqual("task prompt: a body's first line that repeats the title is left out",
                                TaskPrompt.text(title: "T", body: "T\n\nMore detail.", other: nil),
                                "T\n\nMore detail.\n\nReview: no separate review was requested.\n"))
    outcomes.append(expectEqual("task prompt: a body that only starts like the title is kept",
                                TaskPrompt.text(title: "T", body: "T and more", other: nil),
                                "T\n\nT and more\n\nReview: no separate review was requested.\n"))
    outcomes.append(expectEqual("task prompt: no other model says no separate review",
                                TaskPrompt.text(title: "T", body: "", sessionRole: .reviewer, other: nil),
                                "T\n\nReview: no separate review was requested.\n"))
    outcomes.append(expectEqual("task prompt: an implementing session names its independent reviewer",
                                TaskPrompt.text(title: "T", body: "", sessionRole: .implementer, other: codex),
                                "T\n\nReviewer: Codex gpt-6-luna (high), independent of this session - /agentic-work\n"))
    outcomes.append(expectEqual("task prompt: a reviewing session names its implementer",
                                TaskPrompt.text(title: "T", body: "", sessionRole: .reviewer, other: claude),
                                "T\n\nYou are the reviewer. Implementer: Claude opus (high) - /agentic-work\n"))
    let extra = TaskPrompt.text(title: "T", body: "B", other: nil, extraText: "  Extra line.  ")
    outcomes.append(expectEqual("task prompt: extra text follows the body, trimmed",
                                extra,
                                "T\n\nB\n\nExtra line.\n\nReview: no separate review was requested.\n"))
    outcomes.append(expectEqual("task prompt: extra text follows the title when there is no body",
                                TaskPrompt.text(title: "T", body: "", other: nil, extraText: "Extra"),
                                "T\n\nExtra\n\nReview: no separate review was requested.\n"))
    outcomes.append(expectEqual("task prompt: blank extra text adds nothing",
                                TaskPrompt.text(title: "T", body: "B", other: nil, extraText: " \n\t "),
                                TaskPrompt.text(title: "T", body: "B", other: nil)))
    outcomes.append(expectEqual("task prompt: free adds no prefix",
                                TaskPrompt.text(title: "T", body: "", other: nil, mode: .free),
                                "T\n\nReview: no separate review was requested.\n"))
    outcomes.append(expect("task prompt: implement starts with w:",
                           TaskPrompt.text(title: "T", body: "", mode: .implement).hasPrefix("w: T\n\n")))
    outcomes.append(expect("task prompt: talk starts with t:",
                           TaskPrompt.text(title: "T", body: "", mode: .talk).hasPrefix("t: T\n\n")))
    let imagePaths = ["/work/a.png", "/work/b.png"]
    outcomes.append(expectEqual("task prompt: image paths are listed after the extra text",
                                TaskPrompt.text(title: "T", body: "B", other: nil, extraText: "E", images: imagePaths),
                                "T\n\nB\n\nE\n\nImages (open each file to see it):\n- /work/a.png\n- /work/b.png\n\n"
                                    + "Review: no separate review was requested.\n"))
    outcomes.append(expectEqual("task prompt: no images adds no section",
                                TaskPrompt.text(title: "T", body: "B", other: nil, images: []),
                                TaskPrompt.text(title: "T", body: "B", other: nil)))
    outcomes.append(expectEqual("task mode: each mode's prefix",
                                TaskMode.allCases.map(\.promptPrefix), ["", "w: ", "t: "]))
    return outcomes
}
