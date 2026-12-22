import Foundation
import AgenticCore

func repoNoteFileChecks() throws -> [Outcome] {
    try withSandbox { base in
        let root = base.appendingPathComponent("repo", isDirectory: true)
        let sub = root.appendingPathComponent("sub", isDirectory: true)
        try FileManager.default.createDirectory(at: sub, withIntermediateDirectories: true)
        let repo = Repo(id: "r1", name: "repo", path: root.path)
        let gone = Repo(id: "r2", name: "gone", path: base.appendingPathComponent("missing").path)
        let repos = [repo, gone]
        let file = { (name: String) in root.appendingPathComponent(name) }

        var outcomes = [expect("repo note: notes.md at the repo root is a repo note",
                               SidePanelFiles.isRepoNote(file("notes.md"), in: repos))]
        outcomes.append(expect("repo note: notes2.md at the repo root is a repo note",
                               SidePanelFiles.isRepoNote(file("notes2.md"), in: repos)))
        outcomes.append(expect("repo note: daily.md at the repo root is not a repo note",
                               !SidePanelFiles.isRepoNote(file("daily.md"), in: repos)))
        outcomes.append(expect("repo note: notes1.md is not a repo note name",
                               !SidePanelFiles.isRepoNote(file("notes1.md"), in: repos)))
        outcomes.append(expect("repo note: notes.txt is not a repo note",
                               !SidePanelFiles.isRepoNote(file("notes.txt"), in: repos)))
        outcomes.append(expect("repo note: a notes file in a subfolder is not a repo note",
                               !SidePanelFiles.isRepoNote(sub.appendingPathComponent("notes.md"), in: repos)))
        outcomes.append(expect("repo note: a notes file outside every repo is not a repo note",
                               !SidePanelFiles.isRepoNote(base.appendingPathComponent("notes.md"), in: repos)))
        outcomes.append(expect("repo note: a file in an unavailable repo is not a repo note",
                               !SidePanelFiles.isRepoNote(base.appendingPathComponent("missing/notes.md"), in: repos)))
        outcomes.append(expect("repo note: a symlink to a repo note is judged by its target",
                               try symlinkJudgedByTarget(base, root, repos)))
        return outcomes
    }
}

private func symlinkJudgedByTarget(_ base: URL, _ root: URL, _ repos: [Repo]) throws -> Bool {
    let other = base.appendingPathComponent("elsewhere", isDirectory: true)
    try FileManager.default.createDirectory(at: other, withIntermediateDirectories: true)
    try write(other.appendingPathComponent("notes.md"), "x")
    let link = base.appendingPathComponent("link.md")
    try FileManager.default.createSymbolicLink(at: link, withDestinationURL: other.appendingPathComponent("notes.md"))
    return !SidePanelFiles.isRepoNote(link, in: repos)
}

func savesCopyWhenGoneChecks() -> [Outcome] {
    [
        expect("copy when gone: unsaved text of a repo note is saved as a copy",
               NoteSync.savesCopyWhenGone(loaded: "a", editor: "b", isRepoNote: true)),
        expect("copy when gone: a repo note with nothing unsaved gets no copy",
               !NoteSync.savesCopyWhenGone(loaded: "a", editor: "a", isRepoNote: true)),
        expect("copy when gone: unsaved text of a daily or added file is not copied",
               !NoteSync.savesCopyWhenGone(loaded: "a", editor: "b", isRepoNote: false)),
        expect("copy when gone: text typed into a note that was never loaded is saved as a copy",
               NoteSync.savesCopyWhenGone(loaded: nil, editor: "b", isRepoNote: true)),
        expect("copy when gone: an empty editor over no loaded text gets no copy",
               !NoteSync.savesCopyWhenGone(loaded: nil, editor: "", isRepoNote: true)),
        expect("copy when gone: an emptied note with unsaved clearing is saved as a copy",
               NoteSync.savesCopyWhenGone(loaded: "a", editor: "", isRepoNote: true)),
    ]
}

func saveSafetyChecks() -> [Outcome] {
    typealias Sync = NoteSync
    let copies = { (discarded: String, keeping: String?, copied: String?, isRepoNote: Bool) in
        Sync.savesCopy(discarded: discarded, keeping: keeping, copied: copied, isRepoNote: isRepoNote)
    }
    return [
        expect("discarded text: a repo note keeps it as a copy", copies("a", "b", nil, true)),
        expect("discarded text: blank text gets no copy", !copies(" \n\t", "b", nil, true)),
        expect("discarded text: text equal to the kept one gets no copy", !copies("a", "a", nil, true)),
        expect("discarded text: a retry after a failed write makes no second copy", !copies("a", "b", "a", true)),
        expect("discarded text: a newer disk text after a failed write is copied", copies("c", "b", "a", true)),
        expect("discarded text: a daily or added file gets no copy", !copies("a", "b", nil, false)),
        expect("unsaved: edited text that differs from the loaded one is unsaved",
               Sync.holdsUnsaved(loaded: "a", editor: "b", edited: true)),
        expect("unsaved: typed text of a removed file is unsaved",
               Sync.holdsUnsaved(loaded: nil, editor: "b", edited: true)),
        expect("unsaved: text typed back to the loaded one is not unsaved",
               !Sync.holdsUnsaved(loaded: "a", editor: "a", edited: true)),
        expect("unsaved: text the owner never edited is not unsaved",
               !Sync.holdsUnsaved(loaded: nil, editor: "b", edited: false)),
        expect("selection: a failed save of an existing file keeps the selection",
               Sync.holdsSelection(saved: false, fileExists: true)),
        expect("selection: a file that no longer exists never holds the selection",
               !Sync.holdsSelection(saved: false, fileExists: false)),
        expect("selection: a saved file lets the selection move",
               !Sync.holdsSelection(saved: true, fileExists: true)),
    ]
}

func sidePanelFallbackChecks() throws -> [Outcome] {
    try withSandbox { base in
        let repos = try ["b", "a"].map { name in
            let root = base.appendingPathComponent(name, isDirectory: true)
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            try write(root.appendingPathComponent("notes2.md"), "x")
            try write(root.appendingPathComponent("notes.md"), "x")
            return Repo(id: name, name: name, path: root.path)
        }
        let library = RepoNotesLibrary(repos: repos)
        let sections = library.sections()
        let added = base.appendingPathComponent("added.md")
        let listed = SidePanelFiles.all(files: [added], sections: sections,
                                        noteFiles: library.noteFiles(in: sections))
        let names = listed.map { "\($0.deletingLastPathComponent().lastPathComponent)/\($0.lastPathComponent)" }
        return [
            expectEqual("side panel fallback: files come first, then notes in list order",
                        Array(names.dropFirst()), ["b/notes.md", "b/notes2.md", "a/notes.md", "a/notes2.md"]),
            expectEqual("side panel fallback: the added file leads the list", listed.first, added),
        ]
    }
}
