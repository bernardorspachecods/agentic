import Foundation
import AgenticCore

private func append(_ line: String, _ section: String, _ text: String, newParentAtTop: Bool = false) -> String {
    NoteAppend.appending(line: line, toSection: section, in: text, newParentAtTop: newParentAtTop)
}

/// Lines joined with line feeds and a final one; trailing spaces in the owner's shape are kept exactly.
private func lines(_ parts: [String]) -> String {
    parts.joined(separator: "\n") + "\n"
}

/// Adding a line to a section: the owner's shape, case, placement, subsections, no match, edge texts and fences.
func noteAppendChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    let ownerShape = lines([
        "### new design:",
        "https://example.com/design",
        "",
        "### to do list ",
        "- [ ] texto Controlo de users e MFA",
        "- [ ] meter SLA editavel",
        "![](.notes-assets/1795123359230-data-de-inic.png)",
        "- [ ] estilo tipo outlook para paginas como feedback e manutencoa e talvez formaçao ",
    ])
    let ownerExpected = lines([
        "### new design:",
        "https://example.com/design",
        "",
        "### to do list ",
        "- [ ] texto Controlo de users e MFA",
        "- [ ] meter SLA editavel",
        "![](.notes-assets/1795123359230-data-de-inic.png)",
        "- [ ] estilo tipo outlook para paginas como feedback e manutencoa e talvez formaçao ",
        "NEW",
    ])
    let ownerResult = append("NEW", "to do list", ownerShape)
    outcomes.append(expectEqual("note append: owner shape lands after the last to do line", ownerResult, ownerExpected))
    outcomes.append(expectEqual("note append: owner shape keeps every other line",
                                ownerResult.replacingOccurrences(of: "NEW\n", with: ""), ownerShape))
    outcomes.append(expectEqual("note append: a different case matches",
                                append("NEW", "TO DO LIST", ownerShape), ownerExpected))

    let middle = lines(["### A", "- a", "", "### B", "- b"])
    let middleExpected = lines(["### A", "- a", "NEW", "", "### B", "- b"])
    outcomes.append(expectEqual("note append: a blank line before the next heading stays after the new line",
                                append("NEW", "A", middle), middleExpected))
    outcomes.append(expectEqual("note append: the middle section keeps the rest",
                                append("NEW", "A", middle).replacingOccurrences(of: "NEW\n", with: ""), middle))

    let subsections = lines(["## Plan", "intro", "", "### one", "- x", "", "### two", "- y", "", "## Next", "z"])
    let subsectionsExpected = lines(["## Plan", "intro", "", "### one", "- x", "", "### two", "- y", "NEW", "",
                                     "## Next", "z"])
    outcomes.append(expectEqual("note append: a ## section goes after its ### subsections",
                                append("NEW", "Plan", subsections), subsectionsExpected))

    let noMatch = lines(["### A", "- a"])
    outcomes.append(expectEqual("note append: no match adds a section at the end after one blank line",
                                append("NEW", "B", noMatch), lines(["### A", "- a", "", "### B", "NEW"])))
    let noMatchBlank = lines(["### A", "- a", ""])
    outcomes.append(expectEqual("note append: no match after a blank line adds no second blank line",
                                append("NEW", "B", noMatchBlank), lines(["### A", "- a", "", "### B", "NEW"])))
    outcomes.append(expectEqual("note append: empty text gives the section alone",
                                append("NEW", "B", ""), "### B\nNEW\n"))
    outcomes.append(expectEqual("note append: a text with no trailing newline gets one",
                                append("NEW", "A", "### A\n- a"), "### A\n- a\nNEW\n"))
    outcomes.append(expectEqual("note append: no match on a text with no trailing newline",
                                append("NEW", "B", "### A\n- a"), "### A\n- a\n\n### B\nNEW\n"))

    let blankBody = lines(["### A", "", "### B", "- b"])
    outcomes.append(expectEqual("note append: a blank body gets the line right after its heading",
                                append("NEW", "A", blankBody), lines(["### A", "NEW", "", "### B", "- b"])))

    let fenced = lines(["```", "### A", "```"])
    outcomes.append(expectEqual("note append: a heading inside a code fence is not matched",
                                append("NEW", "A", fenced), fenced + "\n### A\nNEW\n"))

    let crlf = "### A\r\n- a\r\n"
    let crlfResult = append("NEW", "A", crlf)
    outcomes.append(expect("note append: CRLF text does not crash and ends with a newline",
                           crlfResult.hasSuffix("\n") && crlfResult.contains("NEW")))
    outcomes += twoLevelChecks()
    return outcomes
}

/// `Parent > Child` sections: the Daily shape, a child found only in its parent, and the missing cases.
private func twoLevelChecks() -> [Outcome] {
    let daily = lines([
        "## 29 November",
        "### desmor-hub",
        "- Focus on getting the app out so we can settle all the bugs sunday",
        "",
        "### agentic",
        "- centralize the launch a session flow, no need for a seperate modal to add a task and to launch it",
        "",
        "# !!! Start mom's app !!!",
    ])
    var outcomes = [Outcome]()
    outcomes.append(expectEqual("two-level: a line goes under the child, before the blank line",
                                append("- x", "29 November > agentic", daily),
                                lines([
                                    "## 29 November",
                                    "### desmor-hub",
                                    "- Focus on getting the app out so we can settle all the bugs sunday",
                                    "",
                                    "### agentic",
                                    "- centralize the launch a session flow, no need for a seperate modal to add a task and to launch it",
                                    "- x",
                                    "",
                                    "# !!! Start mom's app !!!",
                                ])))
    outcomes.append(expectEqual("two-level: a missing child is added after the parent's last line, with one blank line",
                                append("- x", "29 November > data-science", daily),
                                lines([
                                    "## 29 November",
                                    "### desmor-hub",
                                    "- Focus on getting the app out so we can settle all the bugs sunday",
                                    "",
                                    "### agentic",
                                    "- centralize the launch a session flow, no need for a seperate modal to add a task and to launch it",
                                    "",
                                    "### data-science",
                                    "- x",
                                    "",
                                    "# !!! Start mom's app !!!",
                                ])))
    outcomes.append(expectEqual("two-level: a missing parent is added at the top, with its child and the line",
                                append("- x", "30 November > agentic", daily, newParentAtTop: true),
                                lines([
                                    "## 30 November",
                                    "### agentic",
                                    "- x",
                                    "",
                                ]) + daily))
    outcomes.append(expectEqual("two-level: a missing parent is added at the end by default",
                                append("- x", "30 November > agentic", lines(["### A", "- a"])),
                                lines(["### A", "- a", "", "## 30 November", "### agentic", "- x"])))

    let twoParents = lines(["## A", "### x", "- a", "", "## B", "### x", "- b"])
    outcomes.append(expectEqual("two-level: the child is found only inside its parent",
                                append("- new", "B > x", twoParents),
                                lines(["## A", "### x", "- a", "", "## B", "### x", "- b", "- new"])))
    outcomes.append(expectEqual("two-level: a same-named child under another parent is not used",
                                append("- new", "A > x", twoParents),
                                lines(["## A", "### x", "- a", "- new", "", "## B", "### x", "- b"])))
    outcomes.append(expectEqual("two-level: a child heading missing under its parent is added there",
                                append("- x", "P > C", lines(["## P", "- a", "", "## Q", "- q"])),
                                lines(["## P", "- a", "", "### C", "- x", "", "## Q", "- q"])))
    outcomes.append(expectEqual("two-level: a child in its parent is not matched when a later section has it",
                                append("- x", "P > Q", lines(["## Q", "- q", "", "## P", "- p"])),
                                lines(["## Q", "- q", "", "## P", "- p", "", "### Q", "- x"])))
    return outcomes
}
