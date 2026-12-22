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
