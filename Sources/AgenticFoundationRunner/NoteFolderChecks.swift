import Foundation
import AgenticCore

/// Listing, creating, reading, writing and trashing notes.
func listChecks() throws -> [Outcome] {
    try withSandbox { base in
        let missing = NotesFolder(root: base.appendingPathComponent("never-created"))
        let emptyList = try missing.list()
        var outcomes = [expectEqual("list of a missing root is empty", emptyList.count, 0)]

        let root = base.appendingPathComponent("notes")
        try write(root.appendingPathComponent("2020-01-01-0900.md"), "# Antigo\n")
        try write(root.appendingPathComponent("2026-05-01-0900.md"), "# Novo\n")
        try write(root.appendingPathComponent("2024-06-01-0900.md"), "No heading\n")
        try write(root.appendingPathComponent("ignored.txt"), "# Texto\n")
        try write(root.appendingPathComponent(".hidden.md"), "# Oculto\n")
        try write(root.appendingPathComponent("assets/picture.png"), "png")
        try FileManager.default.createDirectory(
            at: root.appendingPathComponent("folder.md"), withIntermediateDirectories: true
        )
        try setModified(root.appendingPathComponent("2020-01-01-0900.md"), localDate(2026, 1, 1, 9, 0))
        try setModified(root.appendingPathComponent("2024-06-01-0900.md"), localDate(2024, 6, 1, 9, 0))
        try setModified(root.appendingPathComponent("2026-05-01-0900.md"), localDate(2020, 1, 1, 9, 0))

        let folder = NotesFolder(root: root)
        let summaries = try folder.list()
        outcomes.append(expectEqual("timestamped notes sort by descending id", summaries.map(\.id),
                                    ["2026-05-01-0900", "2024-06-01-0900", "2020-01-01-0900"]))
        outcomes.append(expectEqual("list ignores non-md, hidden, directories and assets",
                                    summaries.count, 3))
        outcomes.append(expectEqual("list takes titles from the file", summaries.first?.title, "Novo"))
        outcomes.append(expectEqual("modified comes from the file",
                                    summaries.first?.modified, localDate(2020, 1, 1, 9, 0)))
        return outcomes
    }
}

func createChecks() throws -> [Outcome] {
    try withSandbox { base in
        let root = base.appendingPathComponent("created", isDirectory: true)
        let folder = NotesFolder(root: root, now: fixedClock(localDate(2026, 3, 4, 9, 5)))
        let first = try folder.create()
        var outcomes = [expectEqual("create names the note YYYY-MM-DD-HHmm", first, "2026-03-04-0905")]
        outcomes.append(expect("create makes the root when missing", exists(root)))
        outcomes.append(expect("create writes the .md file", exists(root.appendingPathComponent("2026-03-04-0905.md"))))

        try folder.write(first, text: "# Original\n")
        let second = try folder.create()
        let third = try folder.create()
        outcomes.append(expectEqual("create adds -2 on a name collision", second, "2026-03-04-0905-2"))
        outcomes.append(expectEqual("create adds -3 on the next collision", third, "2026-03-04-0905-3"))
        outcomes.append(expectEqual("create never overwrites an existing note",
                                    contents(root.appendingPathComponent("2026-03-04-0905.md")), "# Original\n"))
        return outcomes
    }
}

func readWriteChecks() throws -> [Outcome] {
    try withSandbox { base in
        let folder = NotesFolder(root: base, now: fixedClock(localDate(2026, 1, 2, 3, 4)))
        let id = try folder.create()
        let text = "# Ação ✅\n\nCafé 👋 naïve São Paulo\n"
        try folder.write(id, text: text)
        var outcomes = [expectEqual("read returns what write stored (accents and emoji)", try folder.read(id), text)]
        outcomes.append(expectEqual("write replaces the file bytes", contents(base.appendingPathComponent("2026-01-02-0304.md")), text))
        try folder.write(id, text: "replaced")
        outcomes.append(expectEqual("a second write replaces the text", try folder.read(id), "replaced"))
        outcomes.append(expectThrows("write to an unknown id throws unknownNote", .unknownNote("ghost")) {
            try folder.write("ghost", text: "x")
        })
        outcomes.append(expect("write to an unknown id creates nothing", !exists(base.appendingPathComponent("ghost.md"))))
        return outcomes
    }
}

func deleteChecks() throws -> [Outcome] {
    try withSandbox { base in
        let folder = NotesFolder(root: base, now: fixedClock(localDate(2026, 1, 2, 3, 4)))
        let id = try folder.create()
        try folder.write(id, text: "# Para o lixo\n")
        let trashed = try folder.delete(id)
        var outcomes = [expect("delete removes the note from list()", try folder.list().isEmpty)]
        outcomes.append(expect("delete leaves the note in the Trash, not removed",
                               trashed.map(exists) ?? false, "no Trash location reported"))
        outcomes.append(expectThrows("reading a deleted note throws unknownNote", .unknownNote(id)) {
            try folder.read(id)
        })
        if let trashed {
            try? FileManager.default.removeItem(at: trashed)
        }
        return outcomes
    }
}
