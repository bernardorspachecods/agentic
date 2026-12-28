import Foundation
import AgenticCore

func sidePanelListChecks() throws -> [Outcome] {
    try withSandbox { base in
        let daily = base.appendingPathComponent("agentic/daily.md")
        let notes = base.appendingPathComponent("docs/notes.md")
        let other = base.appendingPathComponent("other/notes.md")
        try write(daily, "daily\n")
        try write(notes, "notes\n")
        try write(other, "other\n")
        let link = base.appendingPathComponent("link.md")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: notes)

        var outcomes = [Outcome]()
        let listed = SidePanelFiles.list(daily: daily, added: [notes, other])
        outcomes.append(expectEqual("side panel list: daily.md comes first",
                                    listed.first?.path, SidePanelFiles.canonical(daily).path))
        outcomes.append(expectEqual("side panel list: added files keep their order",
                                    listed.map(\.path), [daily, notes, other].map { SidePanelFiles.canonical($0).path }))

        let twice = SidePanelFiles.list(daily: daily, added: [notes, notes, daily])
        outcomes.append(expectEqual("side panel list: a file added twice is listed once", twice.count, 2))

        let viaLink = SidePanelFiles.list(daily: daily, added: [link, notes])
        outcomes.append(expectEqual("side panel list: a symlink to a listed file is not listed again",
                                    viaLink.map(\.path), [daily, notes].map { SidePanelFiles.canonical($0).path }))
        outcomes.append(expectEqual("side panel list: a chosen symlink is stored as its target",
                                    SidePanelFiles.canonical(link).path, SidePanelFiles.canonical(notes).path))

        let noDaily = SidePanelFiles.list(daily: nil, added: [notes])
        outcomes.append(expectEqual("side panel list: no daily file leaves only the added files",
                                    noDaily.map(\.path), [SidePanelFiles.canonical(notes).path]))
        return outcomes
    }
}

func sidePanelSelectionChecks() -> [Outcome] {
    let daily = URL(fileURLWithPath: "/work/agentic/daily.md")
    let notes = URL(fileURLWithPath: "/work/docs/notes.md")
    let other = URL(fileURLWithPath: "/work/other/todo.md")
    let listed = [daily, notes]
    var outcomes = [Outcome]()
    outcomes.append(expectEqual("side panel selection: a stored file still listed is kept",
                                SidePanelFiles.selected(stored: notes, listed: listed)?.path, notes.path))
    outcomes.append(expectEqual("side panel selection: a stored file no longer listed falls back to the first",
                                SidePanelFiles.selected(stored: other, listed: listed)?.path, daily.path))
    outcomes.append(expectEqual("side panel selection: nothing stored gives the first",
                                SidePanelFiles.selected(stored: nil, listed: listed)?.path, daily.path))
    outcomes.append(expectEqual("side panel selection: nothing listed gives nil",
                                SidePanelFiles.selected(stored: notes, listed: []), nil))
    return outcomes
}

func sidePanelTitleChecks() -> [Outcome] {
    let unique = [URL(fileURLWithPath: "/a/daily.md"), URL(fileURLWithPath: "/a/notes.md")]
    let shared = [URL(fileURLWithPath: "/work/agentic/daily.md"), URL(fileURLWithPath: "/home/daily.md"),
                  URL(fileURLWithPath: "/home/todo.md")]
    return [
        expectEqual("side panel titles: unique names are the file names",
                    SidePanelFiles.menuTitles(for: unique), ["daily.md", "notes.md"]),
        expectEqual("side panel titles: two files with one name get their parent folder",
                    SidePanelFiles.menuTitles(for: shared), ["agentic/daily.md", "home/daily.md", "todo.md"]),
    ]
}

func sidePanelRootChecks() throws -> [Outcome] {
    try withSandbox { base in
        let root = base.appendingPathComponent("repo", isDirectory: true)
        let nested = base.appendingPathComponent("repo/docs", isDirectory: true)
        try FileManager.default.createDirectory(at: nested, withIntermediateDirectories: true)
        let repos = [Repo(id: "repo", name: "repo", path: root.path)]
        var outcomes = [Outcome]()
        outcomes.append(expectEqual("side panel root: a file at the repo root belongs to the repo",
                                    SidePanelFiles.repoRoot(for: root.appendingPathComponent("daily.md"), in: repos)?.id, "repo"))
        outcomes.append(expectEqual("side panel root: a file in a subfolder does not",
                                    SidePanelFiles.repoRoot(for: nested.appendingPathComponent("a.md"), in: repos)?.id, nil))
        outcomes.append(expectEqual("side panel root: a file outside every repo does not",
                                    SidePanelFiles.repoRoot(for: base.appendingPathComponent("loose.md"), in: repos)?.id, nil))
        return outcomes
    }
}

func sidePanelRuleChecks() -> [Outcome] {
    func facts(open: Bool = true, pinned: Bool = false, pointer: Bool = false,
               focus: Bool = false, menu: Bool = false, entered: Bool = false) -> SidePanelFacts {
        SidePanelFacts(isOpen: open, pinned: pinned, pointerInside: pointer, hasKeyboardFocus: focus,
                       menuOrSheetOpen: menu, pointerHasEntered: entered)
    }
    return [
        expectEqual("side panel close: idle, unpinned, open closes",
                    SidePanelRules.shouldClose(facts()), true),
        expectEqual("side panel close: the pointer leaving closes it, even while it has focus",
                    SidePanelRules.shouldClose(facts(focus: true, entered: true)), true),
        expectEqual("side panel close: opened by hotkey, it waits for the pointer to enter first",
                    SidePanelRules.shouldClose(facts(focus: true)), false),
        expectEqual("side panel close: a pinned panel stays",
                    SidePanelRules.shouldClose(facts(pinned: true, entered: true)), false),
        expectEqual("side panel close: the pointer inside keeps it open",
                    SidePanelRules.shouldClose(facts(pointer: true, entered: true)), false),
        expectEqual("side panel close: an open menu or sheet keeps it open",
                    SidePanelRules.shouldClose(facts(menu: true, entered: true)), false),
        expectEqual("side panel close: a closed panel has nothing to close",
                    SidePanelRules.shouldClose(facts(open: false)), false),
        expectEqual("side panel escape: closes an unpinned panel", SidePanelRules.escapeCloses(facts()), true),
        expectEqual("side panel escape: keeps a pinned panel", SidePanelRules.escapeCloses(facts(pinned: true)), false),
        expectEqual("side panel hotkey: opens a closed panel",
                    SidePanelRules.hotKeyAction(facts(open: false, pinned: true)), .open),
        expectEqual("side panel hotkey: closes an open unpinned panel",
                    SidePanelRules.hotKeyAction(facts()), .close),
        expectEqual("side panel hotkey: brings a pinned panel without the keyboard forward",
                    SidePanelRules.hotKeyAction(facts(pinned: true)), .raise),
        expectEqual("side panel hotkey: closes a pinned panel that has the keyboard",
                    SidePanelRules.hotKeyAction(facts(pinned: true, focus: true)), .close),
        expectEqual("side panel tab: hidden while a pinned panel is open",
                    SidePanelRules.showsTab(isEnabled: true, isOpen: true, pinned: true), false),
        expectEqual("side panel tab: back once a pinned panel is closed",
                    SidePanelRules.showsTab(isEnabled: true, isOpen: false, pinned: true), true),
        expectEqual("side panel tab: gone while the panel is turned off",
                    SidePanelRules.showsTab(isEnabled: false, isOpen: false, pinned: false), false),
    ]
}

func noteSaveChecks() -> [Outcome] {
    typealias Sync = NoteSync
    return [
        expectEqual("save: editor equal to loaded writes nothing",
                    Sync.save(loaded: "a", editor: "a", disk: "z", recreatesMissing: false), .unchanged),
        expectEqual("save: disk still loaded writes the editor",
                    Sync.save(loaded: "a", editor: "b", disk: "a", recreatesMissing: false), .write),
        expectEqual("save: disk already equal to the editor is converged",
                    Sync.save(loaded: "a", editor: "b", disk: "b", recreatesMissing: false), .converged),
        expectEqual("save: disk changed under unsaved text is a conflict, nothing written",
                    Sync.save(loaded: "a", editor: "b", disk: "c", recreatesMissing: false), .conflict),
        expectEqual("save: disk changed while the editor is unchanged writes nothing",
                    Sync.save(loaded: "a", editor: "a", disk: "c", recreatesMissing: false), .unchanged),
        expectEqual("save: a removed chosen file is never created again",
                    Sync.save(loaded: "a", editor: "b", disk: nil, recreatesMissing: false), .gone),
        expectEqual("save: a removed daily.md is created when the owner types",
                    Sync.save(loaded: "a", editor: "b", disk: nil, recreatesMissing: true), .write),
        expectEqual("save: a never-created daily.md is created on the first typed text",
                    Sync.save(loaded: nil, editor: "b", disk: nil, recreatesMissing: true), .write),
        expectEqual("save: a never-created daily.md with no text writes nothing",
                    Sync.save(loaded: nil, editor: "", disk: nil, recreatesMissing: true), .unchanged),
    ]
}

func sidePanelNewNoteChecks() throws -> [Outcome] {
    try withSandbox { base in
        let agentic = base.appendingPathComponent("agentic", isDirectory: true)
        let docs = base.appendingPathComponent("docs", isDirectory: true)
        try FileManager.default.createDirectory(at: agentic, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: docs, withIntermediateDirectories: true)
        let agenticRepo = Repo(id: "agentic", name: "agentic", path: agentic.path)
        let docsRepo = Repo(id: "docs", name: "docs", path: docs.path)
        let missing = Repo(id: "missing", name: "missing", path: base.appendingPathComponent("missing").path)
        let loose = base.appendingPathComponent("loose.md")
        let inDocs = docs.appendingPathComponent("notes.md")

        var outcomes = [Outcome]()
        outcomes.append(expectEqual("side panel new note: a selected file inside a repo picks that repo",
                                    SidePanelFiles.newNoteRepoID(selected: inDocs, repos: [agenticRepo, docsRepo]), "docs"))
        outcomes.append(expectEqual("side panel new note: a selected file outside every repo picks the agentic repo",
                                    SidePanelFiles.newNoteRepoID(selected: loose, repos: [docsRepo, agenticRepo]), "agentic"))
        outcomes.append(expectEqual("side panel new note: no selection picks the agentic repo",
                                    SidePanelFiles.newNoteRepoID(selected: nil, repos: [docsRepo, agenticRepo]), "agentic"))
        outcomes.append(expectEqual("side panel new note: no agentic repo picks the first available repo",
                                    SidePanelFiles.newNoteRepoID(selected: loose, repos: [missing, docsRepo]), "docs"))
        outcomes.append(expectEqual("side panel new note: no available repo gives nil",
                                    SidePanelFiles.newNoteRepoID(selected: inDocs, repos: [missing]), nil))

        let folder = NotesFolder(root: docs, scheme: .repoNotes)
        let id = try folder.create()
        outcomes.append(expect("side panel new note: a created note exists at its fileURL(for:)",
                               FileManager.default.fileExists(atPath: folder.fileURL(for: id).path),
                               "no file at \(folder.fileURL(for: id).path)"))
        return outcomes
    }
}
