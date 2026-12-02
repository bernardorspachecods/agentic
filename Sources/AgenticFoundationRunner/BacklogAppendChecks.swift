import Foundation
import AgenticCore

func backlogAppendChecks() throws -> [Outcome] {
    try withSandbox { base in
        var outcomes = [Outcome]()
        let file = { (root: URL) in root.appendingPathComponent("backlog.md") }
        let folder = { (name: String) throws -> URL in
            let url = base.appendingPathComponent(name, isDirectory: true)
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            return url
        }

        let fresh = try folder("fresh")
        let plans = fresh.appendingPathComponent("plans/backlog.md")
        try write(plans, "### Planned\nkeep\n")
        let created = try BacklogWriter.append(repoRoot: fresh, title: "First", body: "first body")
        outcomes.append(expectEqual("backlog append: new file is created with a header",
                                   try String(contentsOf: file(fresh), encoding: .utf8),
                                   "# Backlog\n\n### First\n\nfirst body\n"))
        outcomes.append(expectEqual("backlog append: new entry is returned", created.heading, "First"))
        outcomes.append(expectEqual("backlog append: plans backlog is never touched",
                                   try String(contentsOf: plans, encoding: .utf8), "### Planned\nkeep\n"))

        let trailing = try folder("trailing")
        try write(file(trailing), "# Intro\nKeep this byte for byte.\n\n### Old\nold body\n")
        let blank = try BacklogWriter.append(repoRoot: trailing, title: "New", body: "   \n  ")
        outcomes.append(expectEqual("backlog append: trailing newline gets one blank line and keeps prefix",
                                   try String(contentsOf: file(trailing), encoding: .utf8),
                                   "# Intro\nKeep this byte for byte.\n\n### Old\nold body\n\n### New\n"))
        outcomes.append(expectEqual("backlog append: blank body returns an empty body", blank.body, ""))

        let unterminated = try folder("unterminated")
        try write(file(unterminated), "### Old\nold")
        _ = try BacklogWriter.append(repoRoot: unterminated, title: "New", body: "new body")
        outcomes.append(expectEqual("backlog append: missing final newline is completed before the entry",
                                   try String(contentsOf: file(unterminated), encoding: .utf8),
                                   "### Old\nold\n\n### New\n\nnew body\n"))

        let fenced = try folder("fenced")
        let fencedBody = "```\n### Not a heading\n```"
        let fencedEntry = try BacklogWriter.append(repoRoot: fenced, title: "Code", body: fencedBody)
        outcomes.append(expectEqual("backlog append: a heading inside a code fence is accepted", fencedEntry.body, fencedBody))

        let refused = try folder("refused")
        try write(file(refused), "### Old\nold body\n")
        let untouched = try String(contentsOf: file(refused), encoding: .utf8)
        do {
            _ = try BacklogWriter.append(repoRoot: refused, title: "   ", body: "")
            outcomes.append(Outcome(name: "backlog append: a blank title is refused", failure: "append succeeded"))
        } catch let error as BacklogWriteError {
            outcomes.append(expectEqual("backlog append: a blank title is refused", error, .invalidTitle))
        }
        do {
            _ = try BacklogWriter.append(repoRoot: refused, title: "Line\nBreak", body: "")
            outcomes.append(Outcome(name: "backlog append: a multiline title is refused", failure: "append succeeded"))
        } catch let error as BacklogWriteError {
            outcomes.append(expectEqual("backlog append: a multiline title is refused", error, .invalidTitle))
        }
        do {
            _ = try BacklogWriter.append(repoRoot: refused, title: "Intro", body: "text\n## Sub")
            outcomes.append(Outcome(name: "backlog append: a body with a heading is refused", failure: "append succeeded"))
        } catch let error as BacklogWriteError {
            outcomes.append(expectEqual("backlog append: a body with a heading is refused", error, .invalidBody))
        }
        outcomes.append(expectEqual("backlog append: refusals leave the file unchanged",
                                   try String(contentsOf: file(refused), encoding: .utf8), untouched))

        let linked = try folder("linked")
        let target = base.appendingPathComponent("outside.md")
        try write(target, "### Linked\n")
        try FileManager.default.createSymbolicLink(at: file(linked), withDestinationURL: target)
        do {
            _ = try BacklogWriter.append(repoRoot: linked, title: "Added", body: "")
            outcomes.append(Outcome(name: "backlog append: a symbolic link is refused", failure: "append succeeded"))
        } catch let error as BacklogWriteError {
            outcomes.append(expectEqual("backlog append: a symbolic link is refused", error, .unsafeFile))
        }
        outcomes.append(expectEqual("backlog append: a symbolic link target stays unchanged",
                                   try String(contentsOf: target, encoding: .utf8), "### Linked\n"))

        let dangling = try folder("dangling")
        try FileManager.default.createSymbolicLink(at: file(dangling),
                                                   withDestinationURL: base.appendingPathComponent("missing.md"))
        do {
            _ = try BacklogWriter.append(repoRoot: dangling, title: "Added", body: "")
            outcomes.append(Outcome(name: "backlog append: a dangling symbolic link is refused", failure: "append succeeded"))
        } catch let error as BacklogWriteError {
            outcomes.append(expectEqual("backlog append: a dangling symbolic link is refused", error, .unsafeFile))
        }
        outcomes.append(expect("backlog append: a dangling symbolic link is not written through",
                               !FileManager.default.fileExists(atPath: base.appendingPathComponent("missing.md").path)))

        let parsed = try folder("parsed")
        try write(file(parsed), "### Earlier\nearlier body\n")
        let last = try BacklogWriter.append(repoRoot: parsed, title: "Later", body: "later body\nsecond line")
        let readBack = BacklogParser.entries(markdown: try String(contentsOf: file(parsed), encoding: .utf8), file: "backlog.md").last
        outcomes.append(expectEqual("backlog append: result is the last entry as the parser reads it back", readBack, last))
        outcomes.append(expectEqual("backlog append: result keeps heading and body",
                                   last, BacklogEntry(file: "backlog.md", heading: "Later", body: "later body\nsecond line",
                                                      key: "backlog:backlog.md#Later")))
        return outcomes
    }
}
