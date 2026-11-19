import Foundation
import AgenticCore

/// Ids that cannot name a note, and notes that are links leading outside the root.
func noteIDSafetyChecks() throws -> [Outcome] {
    try withSandbox { base in
        let root = base.appendingPathComponent("notes", isDirectory: true)
        let outside = base.appendingPathComponent("secret.md")
        try write(outside, "segredo")
        let folder = NotesFolder(root: root, now: fixedClock(localDate(2026, 1, 2, 3, 4)))
        _ = try folder.create()

        var outcomes = [
            expectThrows("read of an empty id throws invalidNoteID", .invalidNoteID("")) { try folder.read("") },
            expectThrows("read of .. throws invalidNoteID", .invalidNoteID("..")) { try folder.read("..") },
            expectThrows("read of . throws invalidNoteID", .invalidNoteID(".")) { try folder.read(".") },
            expectThrows("read of ../secret throws invalidNoteID", .invalidNoteID("../secret")) {
                try folder.read("../secret")
            },
            expectThrows("read of a/b throws invalidNoteID", .invalidNoteID("a/b")) { try folder.read("a/b") },
            expectThrows("read of an absolute path throws invalidNoteID", .invalidNoteID("/etc/hosts")) {
                try folder.read("/etc/hosts")
            },
            expectThrows("write of ../escape throws invalidNoteID", .invalidNoteID("../escape")) {
                try folder.write("../escape", text: "x")
            },
            expectThrows("delete of ../secret throws invalidNoteID", .invalidNoteID("../secret")) {
                try folder.delete("../secret")
            },
            expectThrows("read of an unknown id throws unknownNote", .unknownNote("missing")) {
                try folder.read("missing")
            },
        ]
        outcomes.append(expect("traversal writes created no file outside the root",
                               !exists(base.appendingPathComponent("escape.md"))))
        outcomes.append(expectEqual("traversal delete left the outside file intact",
                                    contents(outside), "segredo"))
        return outcomes
    }
}

func noteLinkSafetyChecks() throws -> [Outcome] {
    try withSandbox { base in
        let root = base.appendingPathComponent("notes", isDirectory: true)
        let outside = base.appendingPathComponent("outside-secret.md")
        try write(outside, "segredo")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(
            at: root.appendingPathComponent("leak.md"), withDestinationURL: outside
        )
        let inside = root.appendingPathComponent("real.md")
        try write(inside, "# Real\n")
        try FileManager.default.createSymbolicLink(
            at: root.appendingPathComponent("alias.md"), withDestinationURL: inside
        )
        let folder = NotesFolder(root: root)

        var outcomes = [
            expectThrows("read through a link leading outside throws unknownNote", .unknownNote("leak")) {
                try folder.read("leak")
            },
            expectThrows("write through a link leading outside throws unknownNote", .unknownNote("leak")) {
                try folder.write("leak", text: "invadido")
            },
            expectThrows("delete through a link leading outside throws unknownNote", .unknownNote("leak")) {
                try folder.delete("leak")
            },
        ]
        outcomes.append(expectEqual("write and delete left the outside file intact",
                                    contents(outside), "segredo"))
        let listedIDs = try folder.list().map(\.id)
        outcomes.append(expect("list leaves out a link leading outside", !listedIDs.contains("leak"),
                               "listed \(listedIDs)"))
        outcomes.append(expectEqual("read follows a link that stays inside the root",
                                    try folder.read("alias"), "# Real\n"))
        return outcomes
    }
}
