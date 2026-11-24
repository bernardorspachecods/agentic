import Foundation
import AgenticCore

/// Three repos under `base`: `alpha` with notes, `beta` with notes and a gone sibling, `empty` with none.
private struct LibraryFixture {
    let alpha: Repo
    let beta: Repo
    let empty: Repo
    let gone: Repo
    let library: RepoNotesLibrary

    init(base: URL) throws {
        func make(_ id: String, _ name: String) throws -> Repo {
            let url = base.appendingPathComponent(name, isDirectory: true)
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            return Repo(id: id, name: name, path: url.path)
        }
        alpha = try make("a1", "alpha")
        beta = try make("b2", "beta")
        empty = try make("e3", "empty")
        gone = Repo(id: "g4", name: "gone", path: base.appendingPathComponent("gone").path)
        try write(URL(fileURLWithPath: alpha.path).appendingPathComponent("notes.md"), "alpha plan\n")
        try write(URL(fileURLWithPath: alpha.path).appendingPathComponent("notes2.md"), "alpha second\n")
        try write(URL(fileURLWithPath: alpha.path).appendingPathComponent("todo.md"), "not a notes file\n")
        try write(URL(fileURLWithPath: beta.path).appendingPathComponent("notes.md"), "beta plan\n")
        try setModified(URL(fileURLWithPath: alpha.path).appendingPathComponent("notes.md"), localDate(2020, 1, 1, 9, 0))
        try setModified(URL(fileURLWithPath: alpha.path).appendingPathComponent("notes2.md"), localDate(2026, 5, 1, 9, 0))
        library = RepoNotesLibrary(repos: [beta, empty, gone, alpha])
    }
}

/// What the sidebar sections show: order, hidden repos, stable note order, filtering.
func repoNotesSectionChecks() throws -> [Outcome] {
    try withSandbox { base in
        let fixture = try LibraryFixture(base: base)
        let library = fixture.library
        let sections = library.sections(matching: "")
        var outcomes = [
            expectEqual("a blank query shows every available repo, also one with no notes, in list order",
                        sections.map(\.repo.id), ["b2", "e3", "a1"]),
            expectEqual("a repo with no notes has an empty section", sections.first { $0.repo.id == "e3" }?.notes, []),
            expect("a repo whose folder is gone has no section", !sections.contains { $0.repo.id == "g4" }),
            expectEqual("a section lists notes in numeric-aware id order",
                        sections.last?.notes.map(\.id), ["notes", "notes2"]),
            expectEqual("a section carries its repo", sections.first?.repo, fixture.beta),
            expectEqual("available repos keep list order and leave out the gone one",
                        library.availableRepos.map(\.id), ["b2", "e3", "a1"]),
        ]
        let second = library.sections(matching: "second")
        outcomes.append(expectEqual("a query that matches one repo hides the other sections",
                                    second.map(\.repo.id), ["a1"]))
        outcomes.append(expectEqual("a query keeps only the matching notes of a section",
                                    second.first?.notes.map(\.id), ["notes2"]))
        outcomes.append(expectEqual("a query matches across repos", library.sections(matching: "plan").map(\.repo.id),
                                    ["b2", "a1"]))
        outcomes.append(expect("a query with no match gives no sections", library.sections(matching: "zzz").isEmpty))
        outcomes.append(expectEqual("a whitespace-only query is a blank query",
                                    library.sections(matching: " \t ").map(\.repo.id), ["b2", "e3", "a1"]))
        outcomes.append(expect("a non-blank query hides a repo with no notes",
                               !library.sections(matching: "plan").contains { $0.repo.id == "e3" }))
        outcomes.append(expectEqual("a query can match a note name",
                                    library.sections(matching: "NOTES2").map(\.repo.id), ["a1"]))
        return outcomes
    }
}

/// Keys, stamps and folders per repo.
func repoNotesKeyChecks() throws -> [Outcome] {
    try withSandbox { base in
        let fixture = try LibraryFixture(base: base)
        let library = fixture.library
        let stamps = library.stamps()
        let alphaNotes = NoteKey(repoID: "a1", noteID: "notes")
        let betaNotes = NoteKey(repoID: "b2", noteID: "notes")
        var outcomes = [
            expectEqual("stamps are keyed by repo and note",
                        Set(stamps.keys), Set([alphaNotes, NoteKey(repoID: "a1", noteID: "notes2"), betaNotes])),
            expect("the same note name in two repos gives two keys", alphaNotes != betaNotes),
            expectEqual("a document id is unique across repos", alphaNotes.documentID, "a1/notes"),
            expect("two repos give different document ids", alphaNotes.documentID != betaNotes.documentID),
        ]
        try setModified(URL(fileURLWithPath: fixture.beta.path).appendingPathComponent("notes.md"),
                        localDate(2030, 1, 1, 9, 0))
        let changed = library.stamps()
        outcomes.append(expect("changing a note's date changes its key", changed[betaNotes] != stamps[betaNotes]))
        outcomes.append(expectEqual("changing a note's date changes no other key",
                                    changed[alphaNotes], stamps[alphaNotes]))

        let folder = try library.folder(for: "a1")
        outcomes.append(expectEqual("a repo's folder reads its note", try folder.read("notes"), "alpha plan\n"))
        outcomes.append(expectEqual("a repo's folder is the repo's root",
                                    folder.root.standardizedFileURL.path,
                                    URL(fileURLWithPath: fixture.alpha.path).standardizedFileURL.path))
        outcomes.append(expectThrows("folder for an unknown repo throws unknownRepo", .unknownRepo("nope")) {
            try library.folder(for: "nope")
        })
        outcomes.append(expectThrows("folder for a repo whose folder is gone throws missingRoot",
                                     .missingRoot(fixture.gone.path)) { try library.folder(for: "g4") })
        return outcomes
    }
}

/// One repo that cannot be read must not hide the others.
func repoNotesUnreadableChecks() throws -> [Outcome] {
    try withSandbox { base in
        let fixture = try LibraryFixture(base: base)
        let locked = URL(fileURLWithPath: fixture.alpha.path)
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: locked.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: locked.path) }
        guard (try? FileManager.default.contentsOfDirectory(atPath: locked.path)) == nil else {
            return [skipped("an unreadable repo is skipped", "this account can read a folder with no permissions")]
        }
        let library = fixture.library
        return [
            expectEqual("an unreadable repo gets no section and the others stay",
                        library.sections(matching: "").map(\.repo.id), ["b2", "e3"]),
            expectEqual("an unreadable repo gives no stamps and the others stay",
                        Set(library.stamps().keys.map(\.repoID)), Set(["b2"])),
            expectEqual("a query still works with an unreadable repo",
                        library.sections(matching: "plan").map(\.repo.id), ["b2"]),
        ]
    }
}

/// Which repo a new note goes to when none is named.
func repoNotesNewNoteChecks() throws -> [Outcome] {
    try withSandbox { base in
        let fixture = try LibraryFixture(base: base)
        let library = fixture.library
        let inBeta = NoteKey(repoID: "b2", noteID: "notes")
        let inGone = NoteKey(repoID: "g4", noteID: "notes")
        let inUnknown = NoteKey(repoID: "zz", noteID: "notes")
        let one = RepoNotesLibrary(repos: [fixture.alpha, fixture.gone])
        let none = RepoNotesLibrary(repos: [fixture.gone])
        return [
            expectEqual("new note goes to the selection's repo", library.repoIDForNewNote(selection: inBeta), "b2"),
            expectEqual("new note with no selection and several repos has no target",
                        library.repoIDForNewNote(selection: nil), nil),
            expectEqual("new note with a selection in a repo that is gone has no target among several",
                        library.repoIDForNewNote(selection: inGone), nil),
            expectEqual("new note with a selection in an unknown repo has no target among several",
                        library.repoIDForNewNote(selection: inUnknown), nil),
            expectEqual("new note goes to the only available repo", one.repoIDForNewNote(selection: nil), "a1"),
            expectEqual("new note goes to the only available repo when the selection's repo is gone",
                        one.repoIDForNewNote(selection: inGone), "a1"),
            expectEqual("new note with no available repo has no target", none.repoIDForNewNote(selection: nil), nil),
            expectEqual("new note with no repos at all has no target",
                        RepoNotesLibrary(repos: []).repoIDForNewNote(selection: inBeta), nil),
        ]
    }
}
