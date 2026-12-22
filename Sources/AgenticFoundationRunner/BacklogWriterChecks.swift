import Foundation
import AgenticCore

func backlogWriterChecks() throws -> [Outcome] {
    try withSandbox { base in
        let root = base.appendingPathComponent("repo", isDirectory: true)
        let file = root.appendingPathComponent("backlog.md")
        let source = "# Intro\nKeep this byte for byte.\n\n### First\nfirst body\n\n## Group\nstays too\n\n### Last\nlast body\n"
        try write(file, source)
        let entries = try parsedEntries(file)
        var outcomes = [Outcome]()

        let first = try BacklogWriter.update(repoRoot: root, entry: entries[0], title: "Renamed", body: "first body")
        let afterTitle = try String(contentsOf: file, encoding: .utf8)
        outcomes.append(expectEqual("backlog writer: title only changes the first section", first.heading, "Renamed"))
        outcomes.append(expectEqual("backlog writer: title only preserves the rest", afterTitle,
                                   "# Intro\nKeep this byte for byte.\n\n### Renamed\n\nfirst body\n\n## Group\nstays too\n\n### Last\nlast body\n"))

        let current = try parsedEntries(file)
        _ = try BacklogWriter.update(repoRoot: root, entry: current[0], title: "Renamed", body: "updated body")
        let afterBody = try String(contentsOf: file, encoding: .utf8)
        outcomes.append(expectEqual("backlog writer: body only changes selected body", afterBody.contains("### Renamed\n\nupdated body"), true))

        let last = try parsedEntries(file)[1]
        _ = try BacklogWriter.update(repoRoot: root, entry: last, title: "Tail", body: "tail changed")
        let afterBoth = try String(contentsOf: file, encoding: .utf8)
        outcomes.append(expectEqual("backlog writer: last entry title and body update", afterBoth.hasSuffix("### Tail\n\ntail changed\n\n"), true))

        do {
            _ = try BacklogWriter.update(repoRoot: root, entry: entries[0], title: "Stale", body: "first body")
            outcomes.append(Outcome(name: "backlog writer: a changed entry is refused", failure: "write succeeded"))
        } catch let error as BacklogWriteError {
            outcomes.append(expectEqual("backlog writer: a changed entry is refused", error, .entryChanged))
        }
        do {
            _ = try BacklogWriter.update(repoRoot: root, entry: BacklogEntry(
                file: "backlog.md", heading: "Missing", body: "", key: "backlog:backlog.md#Missing"
            ), title: "Missing", body: "")
            outcomes.append(Outcome(name: "backlog writer: a missing entry is refused", failure: "write succeeded"))
        } catch let error as BacklogWriteError {
            outcomes.append(expectEqual("backlog writer: a missing entry is refused", error, .entryChanged))
        }
        try write(file, "### Other\nexternal change\n")
        do {
            _ = try BacklogWriter.update(repoRoot: root, entry: entries[0], title: "Unsafe", body: "lost")
            outcomes.append(Outcome(name: "backlog writer: a changed file is refused", failure: "write succeeded"))
        } catch let error as BacklogWriteError {
            outcomes.append(expectEqual("backlog writer: a changed file is refused", error, .entryChanged))
        }
        outcomes.append(expectEqual("backlog writer: refusal keeps external file bytes", try String(contentsOf: file, encoding: .utf8), "### Other\nexternal change\n"))
        let link = root.appendingPathComponent("plans/backlog.md")
        try FileManager.default.createDirectory(at: link.deletingLastPathComponent(), withIntermediateDirectories: true)
        let target = base.appendingPathComponent("outside.md")
        try write(target, "### Linked\n")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: target)
        do {
            _ = try BacklogWriter.update(repoRoot: root, entry: BacklogEntry(
                file: "plans/backlog.md", heading: "Linked", body: "", key: "backlog:plans/backlog.md#Linked"
            ), title: "Linked", body: "")
            outcomes.append(Outcome(name: "backlog writer: a symbolic link is refused", failure: "write succeeded"))
        } catch let error as BacklogWriteError {
            outcomes.append(expectEqual("backlog writer: a symbolic link is refused", error, .unsafeFile))
        }
        outcomes.append(expectEqual("backlog writer: a symbolic link target stays unchanged",
                                   try String(contentsOf: target, encoding: .utf8), "### Linked\n"))
        return outcomes
    }
}

private func parsedEntries(_ file: URL) throws -> [BacklogEntry] {
    BacklogParser.entries(markdown: try String(contentsOf: file, encoding: .utf8), file: "backlog.md")
}
