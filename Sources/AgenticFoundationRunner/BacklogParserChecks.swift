import Foundation
import AgenticCore

private func parse(_ text: String) -> [BacklogEntry] {
    BacklogParser.entries(markdown: text, file: "backlog.md")
}

/// The parser rules: frontmatter, levels, fences, bodies, trailing `#`, duplicate keys and empty input.
func backlogParserChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    let sample = """
    ---
    bkf: document
    ---

    # Backlog

    ## Format

    Each entry states the result and the reason.

    ## P1

    ### Second round of the commercial DB

    **Result:** run the plan.

    **Reason:** gaps found.

    ### Follow the weekly mutation findings

    **Result:** first triage done.
    """
    let sampleEntries = BacklogParser.entries(markdown: sample, file: "plans/backlog.md")
    outcomes.append(expectEqual("backlog parser: sample has two entries", sampleEntries.count, 2))
    outcomes.append(expectEqual("backlog parser: sample first entry", sampleEntries.first, BacklogEntry(
        file: "plans/backlog.md", heading: "Second round of the commercial DB",
        body: "**Result:** run the plan.\n\n**Reason:** gaps found.",
        key: "backlog:plans/backlog.md#Second round of the commercial DB")))
    outcomes.append(expectEqual("backlog parser: sample last entry body", sampleEntries.last?.body,
                                "**Result:** first triage done."))

    let fenced = parse("### Real\n\n```\n### Not an entry\n```\n\n### After\nbody")
    outcomes.append(expectEqual("backlog parser: a ### inside a backtick fence is not an entry",
                                fenced.map(\.heading), ["Real", "After"]))
    outcomes.append(expectEqual("backlog parser: the fence stays in the body",
                                fenced.first?.body, "```\n### Not an entry\n```"))
    let tilde = parse("### Real\n~~~\n### hidden\n~~~\n")
    outcomes.append(expectEqual("backlog parser: a tilde fence hides a ###",
                                tilde.map(\.heading), ["Real"]))
    let fenceHeading = parse("```\n### hidden\n```\n### Shown")
    outcomes.append(expectEqual("backlog parser: a fence before any entry hides its ###",
                                fenceHeading.map(\.heading), ["Shown"]))

    let deep = parse("### Entry\n#### Sub\ntext")
    outcomes.append(expectEqual("backlog parser: #### is not an entry",
                                deep.map(\.heading), ["Entry"]))
    outcomes.append(expectEqual("backlog parser: #### stays in the body",
                                deep.first?.body, "#### Sub\ntext"))

    let trailing = parse("### Title ##  \n### Trail #\n### C#\n")
    outcomes.append(expectEqual("backlog parser: trailing # and spaces are removed from headings",
                                trailing.map(\.heading), ["Title", "Trail", "C"]))
    outcomes.append(expectEqual("backlog parser: a heading with only # and spaces is no entry",
                                parse("### #\n###   \n###\n").count, 0))

    let duplicates = parse("### A\none\n### A\ntwo\n### A\nthree")
    outcomes.append(expectEqual("backlog parser: duplicate keys get ~2 and ~3 in order",
                                duplicates.map(\.key),
                                ["backlog:backlog.md#A", "backlog:backlog.md#A~2", "backlog:backlog.md#A~3"]))
    outcomes.append(expectEqual("backlog parser: duplicate headings keep their own bodies",
                                duplicates.map(\.body), ["one", "two", "three"]))

    outcomes.append(expectEqual("backlog parser: an empty file has no entries", parse("").count, 0))
    outcomes.append(expectEqual("backlog parser: a file without ### has no entries",
                                parse("# Title\n\n## Section\n\nText\n").count, 0))

    let frontmatter = parse("---\n### fake\n---\n### Real\nx")
    outcomes.append(expectEqual("backlog parser: frontmatter is skipped",
                                frontmatter.map(\.heading), ["Real"]))
    let unclosed = parse("---\n### Real\n")
    outcomes.append(expectEqual("backlog parser: a frontmatter without a closing --- is not skipped",
                                unclosed.map(\.heading), ["Real"]))

    let bounded = parse("### A\nx\n\n## Section\ny\n# Top\nz\n### B\n\n\nw\n\n")
    outcomes.append(expectEqual("backlog parser: a ## or # ends the body",
                                bounded.first?.body, "x"))
    outcomes.append(expectEqual("backlog parser: a body is trimmed of blank lines at both ends",
                                bounded.last?.body, "w"))

    let crlf = parse("### A\r\nline one\r\n### B\r\nline two\r\n")
    outcomes.append(expectEqual("backlog parser: CRLF line breaks",
                                crlf.map(\.body), ["line one", "line two"]))
    return outcomes
}
