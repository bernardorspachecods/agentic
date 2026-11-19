import Foundation
import AgenticCore

/// `NotesFolder.stamps()`: the same notes as `list()` with their dates, and changes detected.
func stampsChecks() throws -> [Outcome] {
    try withSandbox { base in
        let missing = NotesFolder(root: base.appendingPathComponent("never-created"))
        var outcomes = [expectEqual("stamps of a missing root is empty", try missing.stamps().count, 0)]

        let root = base.appendingPathComponent("notes")
        try write(root.appendingPathComponent("a.md"), "# A\n")
        try write(root.appendingPathComponent("b.md"), "B\n")
        try write(root.appendingPathComponent("ignored.txt"), "# Texto\n")
        try write(root.appendingPathComponent(".hidden.md"), "# Oculto\n")
        try write(root.appendingPathComponent("assets/picture.png"), "png")
        try FileManager.default.createDirectory(
            at: root.appendingPathComponent("folder.md"), withIntermediateDirectories: true
        )
        let outside = base.appendingPathComponent("outside.md")
        try write(outside, "# Fora\n")
        try FileManager.default.createSymbolicLink(
            at: root.appendingPathComponent("escape.md"), withDestinationURL: outside
        )
        try setModified(root.appendingPathComponent("a.md"), localDate(2025, 2, 1, 8, 0))
        try setModified(root.appendingPathComponent("b.md"), localDate(2026, 4, 1, 8, 0))

        let folder = NotesFolder(root: root)
        let stamps = try folder.stamps()
        let listed = try folder.list()
        outcomes.append(expectEqual("stamps ids match list() ids",
                                    Set(stamps.keys), Set(listed.map(\.id))))
        outcomes.append(expectEqual("stamps ignore non-md, hidden, directories and escaping links",
                                    Set(stamps.keys), ["a", "b"]))
        outcomes.append(expectEqual("stamps dates match list() dates",
                                    listed.allSatisfy { stamps[$0.id] == $0.modified }, true))

        try write(root.appendingPathComponent("a.md"), "# A changed\n")
        try setModified(root.appendingPathComponent("a.md"), localDate(2025, 2, 1, 9, 0))
        let rewritten = try folder.stamps()
        outcomes.append(expect("stamps change when a file is rewritten", rewritten["a"] != stamps["a"]))
        outcomes.append(expectEqual("stamps keep the other note's date", rewritten["b"], stamps["b"]))

        try write(root.appendingPathComponent("c.md"), "# Novo\n")
        let added = try folder.stamps()
        outcomes.append(expect("stamps gain a note when one is added", added["c"] != nil && added.count == 3))

        try FileManager.default.removeItem(at: root.appendingPathComponent("b.md"))
        let removed = try folder.stamps()
        outcomes.append(expect("stamps lose a note when one is removed", removed["b"] == nil && removed.count == 2))
        return outcomes
    }
}
