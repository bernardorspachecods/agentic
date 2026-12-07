import Foundation
import AgenticCore

func taskPromptChecks() -> [Outcome] {
    let text = TaskPrompt.text(title: "Fix login", body: "First line.\n\nSecond line.")
    var outcomes = [Outcome]()
    outcomes.append(expect("task prompt: the title is the first line", text.hasPrefix("Fix login\n\n")))
    outcomes.append(expect("task prompt: the body follows the title", text.contains("\n\nFirst line.\n\nSecond line.\n")))
    outcomes.append(expect("task prompt: no Source line", !text.contains("Source:")))
    outcomes.append(expect("task prompt: no Implementer line is ever written",
                           !TaskPrompt.text(title: "T", body: "B", extraText: "E", images: ["/work/a.png"]).contains("Implementer")))
    outcomes.append(expect("task prompt: no independent implementer wording is ever written",
                           !TaskPrompt.text(title: "T", body: "B").lowercased().contains("independent")))
    outcomes.append(expectEqual("task prompt: the body is trimmed",
                                TaskPrompt.text(title: "T", body: "  x  "),
                                "T\n\nx\n"))
    outcomes.append(expectEqual("task prompt: a body that only repeats the title is left out",
                                TaskPrompt.text(title: "Open a dev session", body: " Open a dev session \n"),
                                "Open a dev session\n"))
    outcomes.append(expectEqual("task prompt: a body's first line that repeats the title is left out",
                                TaskPrompt.text(title: "T", body: "T\n\nMore detail."),
                                "T\n\nMore detail.\n"))
    outcomes.append(expectEqual("task prompt: a title cut from the body's first line is not repeated",
                                TaskPrompt.text(title: "T", body: "T and more"),
                                "T and more\n"))
    outcomes.append(expectEqual("task prompt: a cut title keeps the mode prefix and the whole body",
                                TaskPrompt.text(title: "Fix the lo", body: "Fix the login\n\nDetail", mode: .implement),
                                "w: Fix the login\n\nDetail\n"))
    outcomes.append(expectEqual("task prompt: a heading that differs from the body is kept",
                                TaskPrompt.text(title: "Heading", body: "Other text"),
                                "Heading\n\nOther text\n"))
    outcomes.append(expectEqual("task prompt: a title alone is the whole prompt",
                                TaskPrompt.text(title: "T", body: ""),
                                "T\n"))
    let extra = TaskPrompt.text(title: "T", body: "B", extraText: "  Extra line.  ")
    outcomes.append(expectEqual("task prompt: extra text follows the body, trimmed",
                                extra,
                                "T\n\nB\n\nExtra line.\n"))
    outcomes.append(expectEqual("task prompt: extra text follows the title when there is no body",
                                TaskPrompt.text(title: "T", body: "", extraText: "Extra"),
                                "T\n\nExtra\n"))
    outcomes.append(expectEqual("task prompt: blank extra text adds nothing",
                                TaskPrompt.text(title: "T", body: "B", extraText: " \n\t "),
                                TaskPrompt.text(title: "T", body: "B")))
    outcomes.append(expectEqual("task prompt: free adds no prefix",
                                TaskPrompt.text(title: "T", body: "", mode: .free),
                                "T\n"))
    outcomes.append(expect("task prompt: implement starts with w:",
                           TaskPrompt.text(title: "T", body: "", mode: .implement).hasPrefix("w: T\n")))
    outcomes.append(expect("task prompt: talk starts with t:",
                           TaskPrompt.text(title: "T", body: "", mode: .talk).hasPrefix("t: T\n")))
    let imagePaths = ["/work/a.png", "/work/b.png"]
    outcomes.append(expectEqual("task prompt: image paths are listed after the extra text",
                                TaskPrompt.text(title: "T", body: "B", extraText: "E", images: imagePaths),
                                "T\n\nB\n\nE\n\nImages (open each file to see it):\n- /work/a.png\n- /work/b.png\n"))
    outcomes.append(expectEqual("task prompt: no images adds no section",
                                TaskPrompt.text(title: "T", body: "B", images: []),
                                TaskPrompt.text(title: "T", body: "B")))
    outcomes.append(expectEqual("task mode: each mode's prefix",
                                TaskMode.allCases.map(\.promptPrefix), ["", "w: ", "t: "]))
    return outcomes
}
