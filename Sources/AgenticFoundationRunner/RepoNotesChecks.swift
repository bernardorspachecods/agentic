import Foundation
import AgenticCore

/// Which names a repository notes file may have.
func repoNoteNameChecks() -> [Outcome] {
    let accepted = ["notes", "notes2", "notes9", "notes10", "notes20", "notes100"]
    let rejected = ["notes1", "notes0", "notes02", "notes001", "Notes", "NOTES", "notes ", "notes 2",
                    "notes-2", "note", "notesx", "xnotes", "notes2a", "notes²", "", "todo"]
    var outcomes = accepted.map { name in
        expect("repo note name \(name) is accepted", NoteRules.isRepoNoteName(name))
    }
    outcomes += rejected.map { name in
        expect("repo note name '\(name)' is rejected", !NoteRules.isRepoNoteName(name))
    }
    return outcomes
}

/// What a repository folder lists and refuses.
func repoNotesListChecks() throws -> [Outcome] {
    try withSandbox { base in
        let root = base.appendingPathComponent("repo", isDirectory: true)
        try write(root.appendingPathComponent("notes.md"), "# Plan\n")
        try write(root.appendingPathComponent("notes2.md"), "second")
        try write(root.appendingPathComponent("notes10.md"), "tenth")
        try write(root.appendingPathComponent("notes1.md"), "not a notes file")
        try write(root.appendingPathComponent("notes02.md"), "not a notes file")
        try write(root.appendingPathComponent("Notes3.md"), "not a notes file")
        try write(root.appendingPathComponent("README.md"), "# Readme\n")
        try write(root.appendingPathComponent("todo.md"), "todo")
        try write(root.appendingPathComponent("notes3.txt"), "text")
        try write(root.appendingPathComponent("docs/notes4.md"), "in a subfolder")
        try FileManager.default.createDirectory(
            at: root.appendingPathComponent("notes5.md"), withIntermediateDirectories: true
        )
        try setModified(root.appendingPathComponent("notes.md"), localDate(2020, 1, 1, 9, 0))
        try setModified(root.appendingPathComponent("notes2.md"), localDate(2026, 5, 1, 9, 0))
        try setModified(root.appendingPathComponent("notes10.md"), localDate(2023, 5, 1, 9, 0))
        let outside = base.appendingPathComponent("outside.md")
        try write(outside, "secret")
        try FileManager.default.createSymbolicLink(
            at: root.appendingPathComponent("notes6.md"), withDestinationURL: outside
        )

        let folder = NotesFolder(root: root, scheme: .repoNotes)
        let summaries = try folder.list()
        var outcomes = [
            expectEqual("repo list uses numeric-aware id order", summaries.map(\.id), ["notes", "notes2", "notes10"]),
            expectEqual("repo list titles are the names", summaries.map(\.title), ["notes", "notes2", "notes10"]),
            expectEqual("repo stamps cover the same notes", Set(try folder.stamps().keys), Set(["notes", "notes2", "notes10"])),
            expectEqual("repo read returns the text", try folder.read("notes"), "# Plan\n"),
            expectThrows("repo read of a non-notes file throws invalidNoteID", .invalidNoteID("todo")) {
                try folder.read("todo")
            },
            expectThrows("repo read of notes1 throws invalidNoteID", .invalidNoteID("notes1")) {
                try folder.read("notes1")
            },
            expectThrows("repo write to README throws invalidNoteID", .invalidNoteID("README")) {
                try folder.write("README", text: "x")
            },
            expectThrows("repo delete of todo throws invalidNoteID", .invalidNoteID("todo")) {
                try folder.delete("todo")
            },
            expectThrows("repo discard of todo throws invalidNoteID", .invalidNoteID("todo")) {
                try folder.discardIfBlank("todo")
            },
            expectThrows("repo read through a link leading outside throws unknownNote", .unknownNote("notes6")) {
                try folder.read("notes6")
            },
        ]
        outcomes.append(expectEqual("the refused operations left the other files as they were",
                                    contents(root.appendingPathComponent("todo.md")), "todo"))
        outcomes.append(expectEqual("repo search matches text", try folder.search("second").map(\.id), ["notes2"]))
        outcomes.append(expectEqual("repo search matches the name", try folder.search("NOTES2").map(\.id), ["notes2"]))

        let timestamped = NotesFolder(root: root)
        outcomes.append(expect("the default scheme still lists every md file",
                               try timestamped.list().map(\.id).contains("todo")))
        return outcomes
    }
}

/// Creating a note in a repository: first free name, an empty file, and no new folder.
func repoNotesCreateChecks() throws -> [Outcome] {
    try withSandbox { base in
        let root = base.appendingPathComponent("repo", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let folder = NotesFolder(root: root, scheme: .repoNotes)

        let first = try folder.create()
        let second = try folder.create()
        let third = try folder.create()
        var outcomes = [
            expectEqual("the first repo note is notes", first, "notes"),
            expectEqual("the second repo note is notes2", second, "notes2"),
            expectEqual("the third repo note is notes3", third, "notes3"),
            expectEqual("a new repo note is an empty file",
                        contents(root.appendingPathComponent("notes.md")), ""),
        ]

        try folder.write(first, text: "kept")
        try FileManager.default.removeItem(at: root.appendingPathComponent("notes2.md"))
        let filled = try folder.create()
        outcomes.append(expectEqual("create fills the gap left by a removed note", filled, "notes2"))
        outcomes.append(expectEqual("create never overwrites an existing note",
                                    contents(root.appendingPathComponent("notes.md")), "kept"))
        try write(root.appendingPathComponent("notes4.md"), "by hand")
        outcomes.append(expectEqual("create skips names taken by files the app did not make",
                                    try folder.create(), "notes5"))
        outcomes.append(expectEqual("create leaves a hand-made note alone",
                                    contents(root.appendingPathComponent("notes4.md")), "by hand"))

        let missing = base.appendingPathComponent("gone", isDirectory: true)
        let missingFolder = NotesFolder(root: missing, scheme: .repoNotes)
        outcomes.append(expectThrows("create in a missing repo folder throws missingRoot",
                                     .missingRoot(missing.path)) { try missingFolder.create() })
        outcomes.append(expect("create in a missing repo folder makes no folder", !exists(missing)))
        outcomes.append(expect("the default scheme still creates its missing root", {
            let made = base.appendingPathComponent("made", isDirectory: true)
            return (try? NotesFolder(root: made).create()) != nil && exists(made)
        }()))
        return outcomes
    }
}

/// A name that differs only by case counts as taken on a case-insensitive disk.
func repoNotesCaseChecks() throws -> [Outcome] {
    try withSandbox { base in
        let root = base.appendingPathComponent("repo", isDirectory: true)
        try write(root.appendingPathComponent("Notes.md"), "capital")
        guard exists(root.appendingPathComponent("notes.md")) else {
            return [skipped("create treats Notes.md as taking notes", "this disk is case-sensitive")]
        }
        let folder = NotesFolder(root: root, scheme: .repoNotes)
        return [
            expectEqual("create skips notes when Notes.md exists", try folder.create(), "notes2"),
            expectEqual("Notes.md is not listed", try folder.list().map(\.id), ["notes2"]),
            expectEqual("Notes.md keeps its text", contents(root.appendingPathComponent("Notes.md")), "capital"),
        ]
    }
}

/// What counts as blank in a repository note, and what `discardIfBlank` does about it.
func repoNotesBlankChecks() throws -> [Outcome] {
    try withSandbox { base in
        let root = base.appendingPathComponent("repo", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let folder = NotesFolder(root: root, scheme: .repoNotes)
        let fresh = try folder.create()
        let spaced = try folder.create()
        try folder.write(spaced, text: " \n\t\n  ")
        let typed = try folder.create()
        try folder.write(typed, text: "Something\n")

        var outcomes = [
            expectEqual("a new repo note is blank", try folder.discardIfBlank(fresh), true),
            expectEqual("a whitespace-only repo note is blank", try folder.discardIfBlank(spaced), true),
            expectEqual("a repo note with text is kept", try folder.discardIfBlank(typed), false),
        ]
        outcomes.append(expect("the blank notes are gone", !exists(root.appendingPathComponent("notes.md"))
                               && !exists(root.appendingPathComponent("notes2.md"))))
        outcomes.append(expectEqual("the repo note with text keeps its text",
                                    contents(root.appendingPathComponent("notes3.md")), "Something\n"))
        return outcomes
    }
}
