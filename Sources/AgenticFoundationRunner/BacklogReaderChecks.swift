import Foundation
import AgenticCore

/// The reader: which backlog files count, and that a missing, linked, folder or unreadable path adds nothing.
func backlogReaderChecks() throws -> [Outcome] {
    try withSandbox { base in
        let root = base.appendingPathComponent("repo", isDirectory: true)
        var outcomes = [Outcome]()
        func headings() -> [String] {
            BacklogReader.entries(repoRoot: root).map { "\($0.file)|\($0.heading)" }
        }

        outcomes.append(expectEqual("backlog reader: a missing repo root gives no entries", headings(), []))

        try write(root.appendingPathComponent("backlog.md"), "### One\nx\n")
        try write(root.appendingPathComponent("plans/backlog.md"), "### Two\ny\n")
        outcomes.append(expectEqual("backlog reader: both files, root file first",
                                    headings(), ["backlog.md|One", "plans/backlog.md|Two"]))
        outcomes.append(expectEqual("backlog reader: the key names the file",
                                    BacklogReader.entries(repoRoot: root).last?.key,
                                    "backlog:plans/backlog.md#Two"))

        try FileManager.default.removeItem(at: root.appendingPathComponent("backlog.md"))
        outcomes.append(expectEqual("backlog reader: only plans/backlog.md", headings(), ["plans/backlog.md|Two"]))

        try FileManager.default.removeItem(at: root.appendingPathComponent("plans/backlog.md"))
        let target = base.appendingPathComponent("elsewhere.md")
        try write(target, "### Linked\n")
        try FileManager.default.createSymbolicLink(atPath: root.appendingPathComponent("backlog.md").path,
                                                   withDestinationPath: target.path)
        outcomes.append(expectEqual("backlog reader: a symbolic link is skipped", headings(), []))
        try FileManager.default.removeItem(at: root.appendingPathComponent("backlog.md"))

        try FileManager.default.createDirectory(at: root.appendingPathComponent("backlog.md", isDirectory: true),
                                                withIntermediateDirectories: true)
        try write(root.appendingPathComponent("backlog.md/inside.md"), "### Inside\n")
        outcomes.append(expectEqual("backlog reader: a folder named backlog.md is skipped", headings(), []))
        try FileManager.default.removeItem(at: root.appendingPathComponent("backlog.md"))

        try Data([0xFF, 0xFE, 0x00]).write(to: root.appendingPathComponent("backlog.md"))
        outcomes.append(expectEqual("backlog reader: a file that is not UTF-8 is skipped", headings(), []))
        return outcomes
    }
}
