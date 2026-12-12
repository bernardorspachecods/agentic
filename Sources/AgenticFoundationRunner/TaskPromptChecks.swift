import Foundation
import AgenticCore

func taskPromptChecks() -> [Outcome] {
    let text = TaskPrompt.text(heading: "Fix login", body: "First line.\n\nSecond line.")
    var outcomes = [Outcome]()
    outcomes.append(expect("task prompt: the heading is the first line", text.hasPrefix("Fix login\n\n")))
    outcomes.append(expect("task prompt: the body follows the heading", text.contains("\n\nFirst line.\n\nSecond line.\n")))
    outcomes.append(expect("task prompt: no Source line", !text.contains("Source:")))
    outcomes.append(expect("task prompt: no Implementer line is ever written",
                           !TaskPrompt.text(heading: "T", body: "B", extraText: "E", images: ["/work/a.png"]).contains("Implementer")))
    outcomes.append(expect("task prompt: no independent implementer wording is ever written",
                           !TaskPrompt.text(heading: "T", body: "B").lowercased().contains("independent")))
    outcomes.append(expectEqual("task prompt: the body is trimmed",
                                TaskPrompt.text(heading: "T", body: "  x  "),
                                "T\n\nx\n"))
    outcomes.append(expectEqual("task prompt: without a heading the body is the whole prompt",
                                TaskPrompt.text(body: "Fix the login\n\nDetail", mode: .implement),
                                "w: Fix the login\n\nDetail\n"))
    let repeated = [
        ("plain", "Fix the login now"),
        ("image inside the line", "Fix the ![](/a.png) login now"),
        ("image on its own line", "![](/a.png)\nFix the login now"),
        ("list marker", "- Fix the login now"),
        ("heading marker", "## Fix the login now"),
        ("double space", "Fix  the login now")
    ]
    for (name, body) in repeated {
        outcomes.append(expectEqual("task prompt: a heading taken from the body is not repeated, \(name)",
                                    TaskPrompt.text(heading: "Fix the login", body: body),
                                    body + "\n"))
    }
    outcomes.append(expectEqual("task prompt: a heading that differs from the body is kept",
                                TaskPrompt.text(heading: "Heading", body: "Other text"),
                                "Heading\n\nOther text\n"))
    outcomes.append(expectEqual("task prompt: a heading alone is the whole prompt",
                                TaskPrompt.text(heading: "T", body: ""),
                                "T\n"))
    let extra = TaskPrompt.text(heading: "T", body: "B", extraText: "  Extra line.  ")
    outcomes.append(expectEqual("task prompt: extra text follows the body, trimmed",
                                extra,
                                "T\n\nB\n\nExtra line.\n"))
    outcomes.append(expectEqual("task prompt: extra text follows the heading when there is no body",
                                TaskPrompt.text(heading: "T", body: "", extraText: "Extra"),
                                "T\n\nExtra\n"))
    outcomes.append(expectEqual("task prompt: blank extra text adds nothing",
                                TaskPrompt.text(heading: "T", body: "B", extraText: " \n\t "),
                                TaskPrompt.text(heading: "T", body: "B")))
    outcomes.append(expectEqual("task prompt: free adds no prefix",
                                TaskPrompt.text(heading: "T", body: "", mode: .free),
                                "T\n"))
    outcomes.append(expect("task prompt: implement starts with w:",
                           TaskPrompt.text(heading: "T", body: "", mode: .implement).hasPrefix("w: T\n")))
    outcomes.append(expect("task prompt: talk starts with t:",
                           TaskPrompt.text(heading: "T", body: "", mode: .talk).hasPrefix("t: T\n")))
    let imagePaths = ["/work/a.png", "/work/b.png"]
    outcomes.append(expectEqual("task prompt: image paths are listed after the extra text",
                                TaskPrompt.text(heading: "T", body: "B", extraText: "E", images: imagePaths),
                                "T\n\nB\n\nE\n\nImages (open each file to see it):\n- /work/a.png\n- /work/b.png\n"))
    outcomes.append(expectEqual("task prompt: no images adds no section",
                                TaskPrompt.text(heading: "T", body: "B", images: []),
                                TaskPrompt.text(heading: "T", body: "B")))
    outcomes.append(expectEqual("task mode: each mode's prefix",
                                TaskMode.allCases.map(\.promptPrefix), ["", "w: ", "t: "]))
    return outcomes
}
