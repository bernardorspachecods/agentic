import Foundation
import AgenticCore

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

func repoNotesSectionChecks() throws -> [Outcome] {
    try withSandbox { base in
        let fixture = try LibraryFixture(base: base)
        let library = fixture.library
        let sections = library.sections()
        return [
            expectEqual("every available repo has a section, also one with no notes, in list order",
                        sections.map(\.repo.id), ["b2", "e3", "a1"]),
            expectEqual("a repo with no notes has an empty section", sections.first { $0.repo.id == "e3" }?.notes, []),
            expect("a repo whose folder is gone has no section", !sections.contains { $0.repo.id == "g4" }),
            expectEqual("a section lists notes in numeric-aware id order",
                        sections.last?.notes.map(\.id), ["notes", "notes2"]),
            expectEqual("a section carries its repo", sections.first?.repo, fixture.beta),
            expectEqual("available repos keep list order and leave out the gone one",
                        library.availableRepos.map(\.id), ["b2", "e3", "a1"]),
        ]
    }
}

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
                        library.sections().map(\.repo.id), ["b2", "e3"]),
            expectEqual("an unreadable repo gives no stamps and the others stay",
                        Set(library.stamps().keys.map(\.repoID)), Set(["b2"])),
        ]
    }
}
