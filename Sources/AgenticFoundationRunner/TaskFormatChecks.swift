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

/// The file text is exactly the format, and every value reads back equal to what was written.
func taskFileFormatChecks() throws -> [Outcome] {
    try withSandbox { base in
        let store = TaskStore(directory: base.appendingPathComponent("tasks", isDirectory: true))
        let created = Date(timeIntervalSince1970: 1_795_098_720) // 2026-11-19T14:32:00Z
        let card = try store.create(
            repoID: "repo-1", title: "Fix login", body: "Line one\n\nLine three\n",
            source: "notes.md#3", now: created
        )
        let fileURL = try store.fileURL(for: card.id)
        var outcomes = [Outcome]()
        let expectedText = [
            "---", "id: \(card.id)", "repo: repo-1", "status: todo", "title: Fix login",
            "created: 2026-11-19T14:32:00Z", "updated: 2026-11-19T14:32:00Z", "source: notes.md#3", "---",
            "Line one", "", "Line three", "",
        ].joined(separator: "\n")
        outcomes.append(expectEqual("file format: the text is exactly the documented layout",
                                    contents(fileURL) ?? "missing", expectedText))
        outcomes.append(expectEqual("file format: read gives the card back", try store.read(id: card.id), card))

        let full = try store.update(id: card.id, now: created.addingTimeInterval(60)) { task in
            task.implementer = "ana"
            task.model = "model-x"
            task.effort = "high"
            task.reviewer = "bob"
            task.worktree = "/tmp/wt"
            task.branch = "feature/x"
            task.head = "abc123"
            task.tmuxWindow = "@4"
            task.readyNote = "two lines\nin one"
            task.body = "Body with\n---\nmarker inside\n"
        }
        // The file holds the value with its line break as a space, so that is what reads back.
        var written = full
        written.readyNote = "two lines in one"
        outcomes.append(expectEqual("file format: every optional key round trips",
                                    try store.read(id: card.id), written))
        outcomes.append(expectEqual("file format: a line break in a value is written as a space",
                                    try store.read(id: card.id).readyNote ?? "nil", "two lines in one"))
        outcomes.append(expectEqual("file format: the body keeps a line that is three dashes",
                                    try store.read(id: card.id).body, "Body with\n---\nmarker inside\n"))
        let text = contents(fileURL) ?? ""
        outcomes.append(expect("file format: the optional keys are written in the documented order",
                               text.contains("tmux-window: @4\nready-note: two lines in one\n")))

        let empty = try store.update(id: card.id, now: created) { task in
            task.source = ""
            task.body = ""
        }
        outcomes.append(expectEqual("file format: an empty optional value reads back as nil",
                                    try store.read(id: card.id).source ?? "nil", "nil"))
        outcomes.append(expectEqual("file format: an empty body reads back empty", empty.body, ""))

        try write(fileURL, "---\nid: \(card.id)\nrepo: repo-1\nstatus: todo\ntitle: Hand written\n"
            + "created: 2026-11-19T14:32:00Z\nupdated: 2026-11-19T14:32:00.250Z\ncolor: blue\n---\nBody\n")
        let handWritten = try store.read(id: card.id)
        outcomes.append(expectEqual("file format: unknown keys are ignored, fractional seconds are read",
                                    handWritten.title, "Hand written"))
        outcomes.append(expectEqual("file format: the body after a hand-written file", handWritten.body, "Body\n"))
        return outcomes
    }
}

/// Files that are not valid tasks: each one is listed as unreadable and read as `corruptFile`.
func taskFileCorruptChecks() throws -> [Outcome] {
    let id = "t20261119-143200-ab12"
    let good = [
        "id: \(id)", "repo: repo-1", "status: todo", "title: Ok",
        "created: 2026-11-19T14:32:00Z", "updated: 2026-11-19T14:32:00Z",
    ]
    let cases: [(String, [String])] = [
        ("no front matter", ["id: \(id)", "repo: repo-1"]),
        ("front matter not closed", Array(good)),
        ("missing id", good.filter { !$0.hasPrefix("id:") }),
        ("missing repo", good.filter { !$0.hasPrefix("repo:") }),
        ("blank repo", good.map { $0 == "repo: repo-1" ? "repo: " : $0 }),
        ("missing status", good.filter { !$0.hasPrefix("status:") }),
        ("unknown status", good.map { $0 == "status: todo" ? "status: doing" : $0 }),
        ("missing title", good.filter { !$0.hasPrefix("title:") }),
        ("blank title", good.map { $0 == "title: Ok" ? "title:   " : $0 }),
        ("missing created", good.filter { !$0.hasPrefix("created:") }),
        ("bad updated", good.map { $0.hasPrefix("updated:") ? "updated: yesterday" : $0 }),
        ("id differs from the file name", good.map { $0 == "id: \(id)" ? "id: t20261119-143200-cd34" : $0 }),
    ]
    return try withSandbox { base in
        let directory = base.appendingPathComponent("tasks", isDirectory: true)
        let store = TaskStore(directory: directory)
        var outcomes = [Outcome]()
        for (name, lines) in cases {
            let file = directory.appendingPathComponent(id + ".md")
            let text: String
            if name == "no front matter" {
                text = lines.joined(separator: "\n") + "\n"
            } else if name == "front matter not closed" {
                text = "---\n" + lines.joined(separator: "\n") + "\n"
            } else {
                text = "---\n" + lines.joined(separator: "\n") + "\n---\nbody\n"
            }
            try write(file, text)
            let before = try Data(contentsOf: file)
            outcomes.append(expectError("corrupt file: \(name) is refused by read",
                                        TaskError.corruptFile(id + ".md")) { try store.read(id: id) })
            let list = try store.list()
            outcomes.append(expectEqual("corrupt file: \(name) is listed as unreadable", list.unreadable, [id + ".md"]))
            outcomes.append(expectEqual("corrupt file: \(name) is not a task", list.tasks, []))
            outcomes.append(expect("corrupt file: \(name) is left byte for byte",
                                   (try? Data(contentsOf: file)) == before))
            try FileManager.default.removeItem(at: file)
        }
        return outcomes
    }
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
