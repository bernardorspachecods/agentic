import AgenticCore
import AppKit
import Foundation
import Observation

/// Coordinates the notes window. Views send intents here and render what it publishes; views
/// never touch the disk. Every disk operation goes through the `NotesFolder` of the note's repo,
/// found with `RepoNotesLibrary`.
///
/// Saving rule: the editor's text is written 0.5 s after the last edit, and immediately before
/// the selection changes, a note is created or deleted, or the app resigns active or quits.
/// A note whose text equals the text last read or written is never written. The model never removes
/// a note on its own: a note leaves the disk only through the confirmed delete (and a note whose
/// first write failed is removed again, so a failed save leaves no stray file).
///
/// Outside changes: while the app is active the repos' stamps and availability are polled; the rule that decides
/// what an outside change does to the open note is `NoteSync` in Core.
@MainActor
@Observable
final class NotesModel {
    private static let saveDelay: Duration = .milliseconds(500)
    private static let pollInterval: Duration = .seconds(1)

    let reposProvider: @MainActor () -> [Repo]
    /// The Daily document, shown in the detail column while `showsDaily` is true. Its methods are in `NotesModel+Daily.swift`.
    let daily: DailyModel
    private(set) var library: RepoNotesLibrary
    private(set) var sections: [RepoSection] = []
    /// The repos whose folder exists now, in list order. Stored so the views that depend on it
    /// update when a repo's folder appears or disappears.
    private(set) var availableRepos: [Repo] = []
    /// True while the agentic repo is in the list and its folder exists: the Daily row is then in the sidebar.
    private(set) var hasDailyRepo = false
    /// True once the owner chose Daily and no note since. `showsDaily` also needs the repo and no search.
    var dailySelected = false
    var query = "" {
        didSet {
            leaveDailyForSearch()
            refresh()
            applySearchSelection()
            postEditorSearch()
        }
    }
    private(set) var selection: NoteKey?
    /// The note the search rule selected, while it is still the selection. Cleared by any other selection.
    var autoSelectedKey: NoteKey?
    /// The selection saved when the search began; nil when no search is in progress. Set and cleared by
    /// `NotesModel+SearchSelection.swift`.
    var searchSaved: SearchSelection.Saved?
    private(set) var editorText = ""
    var editorFocused = false
    var errorMessage: String?
    /// The note the user asked to delete and has not yet confirmed, with the names the alert shows.
    /// Taken when the request is made, so a search or a refresh cannot change or hide it later.
    private(set) var pendingDeletion: PendingDeletion?

    struct PendingDeletion {
        let key: NoteKey
        let note: String
        let repo: String
    }
    /// The open note, while it has an outside change and unsaved editor text. Its autosave is paused.
    private(set) var conflictKey: NoteKey?

    /// The note whose text is in the editor, and the text last read from or written to it.
    private(set) var loadedKey: NoteKey?
    private var loadedText: String?
    private var debounce: Task<Void, Never>?
    private var pollTask: Task<Void, Never>?
    /// The stamps at the last check.
    private var snapshot: [NoteKey: Date] = [:]

    /// - Parameters:
    ///   - repos: the current repository list; read at every check, so a change in Settings
    ///     shows in the sidebar.
    ///   - daily: the Daily document, which the sidebar's Daily row shows and the detail column edits.
    init(repos: @escaping @MainActor () -> [Repo], daily: DailyModel) {
        self.daily = daily
        reposProvider = repos
        library = RepoNotesLibrary(repos: repos())
        refresh()
        snapshot = library.stamps()
    }

    isolated deinit {
        pollTask?.cancel()
    }

    /// The repo "New Note" uses when none is named, or nil when the choice is not clear. It reads
    /// `availableRepos` so the views that show it update when availability changes.
    var newNoteRepoID: String? {
        _ = availableRepos
        return library.repoIDForNewNote(selection: selection)
    }

    /// The folder of the open note's repo, where its images are saved and found; nil with no note open.
    var imageFolder: NotesFolder? {
        selection.flatMap { try? library.folder(for: $0.repoID) }
    }

    // MARK: - Intents

    /// Saves pending text, then shows the note, leaving Daily first when it is shown. A failed save keeps
    /// the current selection.
    func select(_ key: NoteKey?) {
        guard key != selection || dailySelected else { return }
        guard leaveDaily(), leaveOpenNote() else { return }
        selection = key
        loadSelected()
    }

    /// Creates an empty note in the repo, selects it and puts the cursor in the editor. Cmd+N's creation, after leaving
    /// Daily and the open note as any move does. A failure shows the alert.
    func newNote(in repoID: String) {
        guard leaveDaily(), leaveOpenNote() else { return }
        do {
            selectCreated(try createNoteFile(in: repoID, text: ""))
        } catch {
            errorMessage = Strings.createFailed
        }
    }

    /// Selects a note that was just created: its text is loaded into the editor, which takes the cursor.
    func selectCreated(_ key: NoteKey) {
        refresh()
        selection = key
        loadSelected()
        editorFocused = true
    }

    /// The Markdown for a pasted image, after saving it in the open note's repo; nil when the paste is
    /// text (the editor then pastes it as usual) or when saving failed (an error is shown).
    func markdownForPastedImage(_ pasteboard: NSPasteboard) -> String? {
        guard let key = selection else { return nil }
        do {
            return try ImagePaste.markdown(from: pasteboard, into: { try library.folder(for: key.repoID) })
        } catch {
            errorMessage = Strings.imageSaveFailed
            return nil
        }
    }

    /// Quit: leaves the open note the same way as any other move, so pending text is saved.
    func prepareToQuit() {
        _ = leaveOpenNote()
    }

    /// The editor reports every edit here.
    func editorTextChanged(_ text: String) {
        editorText = text
        if text == loadedText {
            debounce?.cancel()
            debounce = nil
        } else {
            scheduleSave()
        }
    }

    /// Asks to delete a note: records it so the window can ask for confirmation. Nothing is saved,
    /// deleted or selected until `confirmDelete()`. A note that is not on disk, or a repo that is
    /// not in the list, records nothing.
    func requestDelete(_ key: NoteKey) {
        guard let repo = library.repos.first(where: { $0.id == key.repoID }),
              let stamps = try? library.folder(for: key.repoID).stamps(),
              stamps[key.noteID] != nil else { return }
        pendingDeletion = PendingDeletion(key: key, note: key.noteID, repo: repo.name)
    }

    /// Asks to delete the selected note; nothing happens with no selection.
    func deleteSelected() {
        guard let selection else { return }
        requestDelete(selection)
    }

    /// The alert's answer "Delete": moves the pending note to the Trash.
    func confirmDelete() {
        guard let pending = pendingDeletion else { return }
        pendingDeletion = nil
        delete(pending.key)
    }

    /// The alert's answer "Cancel", or any other way of closing it: nothing changes.
    func cancelDelete() {
        pendingDeletion = nil
    }

    /// Moves a note to the Trash. If it was selected, the note now in its place is selected.
    private func delete(_ key: NoteKey) {
        guard key == selection ? leaveOpenNote() : flushPendingSave() else { return }
        let ordered = orderedKeys
        let index = ordered.firstIndex(of: key)
        do {
            try library.folder(for: key.repoID).delete(key.noteID)
        } catch {
            errorMessage = Strings.deleteFailed
            return
        }
        refresh()
        guard key == selection else { return }
        let remaining = orderedKeys
        selection = index.flatMap { remaining.indices.contains($0) ? remaining[$0] : nil }
        loadSelected()
    }

    /// Conflict answer "Keep my version": the editor text replaces the disk text, and autosave resumes.
    func keepEditorVersion() {
        guard let key = conflictKey, key == loadedKey else { return }
        do {
            try library.folder(for: key.repoID).write(key.noteID, text: editorText)
        } catch {
            errorMessage = Strings.saveFailed
            return
        }
        loadedText = editorText
        conflictKey = nil
        refresh()
    }

    /// Conflict answer "Use the disk version": the editor text is first saved as a new note, then the
    /// disk text is shown and autosave resumes. Nothing is lost if either step fails.
    func useDiskVersion() {
        guard let key = conflictKey, key == loadedKey, copyAsNewNote(editorText, in: key.repoID) != nil else { return }
        do {
            let disk = try library.folder(for: key.repoID).read(key.noteID)
            loadedText = disk
            editorText = disk
            conflictKey = nil
        } catch {
            errorMessage = Strings.loadFailed
        }
    }

    /// Starts watching the repos: checks at once, then once per poll interval. Called when the
    /// app becomes active.
    func resumeFolderWatch() {
        checkFolder()
        guard pollTask == nil else { return }
        pollTask = Task { [weak self] in
            while true {
                try? await Task.sleep(for: Self.pollInterval)
                guard !Task.isCancelled, let self else { return }
                self.checkFolder()
            }
        }
    }

    /// Stops watching. Called when the app resigns active.
    func pauseFolderWatch() {
        pollTask?.cancel()
        pollTask = nil
    }

    /// Writes the pending text, if any. Returns false when the write failed; the text stays in
    /// the editor and nothing is lost. While a conflict is pending nothing is written.
    @discardableResult
    func flushPendingSave() -> Bool {
        debounce?.cancel()
        debounce = nil
        guard conflictKey == nil, let key = loadedKey, let loadedText, editorText != loadedText else { return true }
        do {
            try library.folder(for: key.repoID).write(key.noteID, text: editorText)
            self.loadedText = editorText
            refresh()
            return true
        } catch {
            errorMessage = Strings.saveFailed
            return false
        }
    }

    // MARK: - Leaving a note

    /// The one way out of the open note, used by select, new note, delete of the open note and
    /// quit. Pending text is saved first. With a conflict pending, the editor text goes to a new
    /// note in the same repo and the disk version stays as the outside program wrote it. Returns
    /// false when the text could not be saved; the note then stays open.
    func leaveOpenNote() -> Bool {
        guard let conflict = conflictKey else { return flushPendingSave() }
        return copyAsNewNote(editorText, in: conflict.repoID) != nil
    }

    /// Saves text as a new note in the repo and returns its key. A note left empty by a failed write
    /// is removed. On failure an error is shown and nil is returned.
    private func copyAsNewNote(_ text: String, in repoID: String) -> NoteKey? {
        do {
            let key = try createNoteFile(in: repoID, text: text)
            refresh()
            return key
        } catch {
            errorMessage = Strings.saveFailed
            return nil
        }
    }

    // MARK: - Outside changes

    private func scheduleSave() {
        debounce?.cancel()
        debounce = Task { [weak self] in
            try? await Task.sleep(for: Self.saveDelay)
            guard !Task.isCancelled else { return }
            self?.flushPendingSave()
        }
    }

    /// One poll. It reads only the stamps; the sections refresh when they changed or the repo list
    /// did, and the open note is read only when its own stamp changed. The board's Create runs it too, so its repo list is current.
    func checkFolder() {
        let repos = reposProvider()
        let reposChanged = repos != library.repos
        if reposChanged {
            library = RepoNotesLibrary(repos: repos)
        }
        let current = library.stamps()
        let availabilityChanged = library.availableRepos != availableRepos
        guard reposChanged || availabilityChanged || current != snapshot else { return }
        let previous = snapshot
        snapshot = current
        refresh()
        guard let key = selection, previous[key] != current[key] else { return }
        syncOpenNote(key)
    }

    /// Applies `NoteSync` to the open note after its file changed on disk.
    private func syncOpenNote(_ key: NoteKey) {
        guard key == loadedKey, let loadedText else { return }
        let disk = try? library.folder(for: key.repoID).read(key.noteID)
        switch NoteSync.decide(loaded: loadedText, editor: editorText, disk: disk) {
        case .unchanged:
            return
        case .reload, .converged:
            guard let disk else { return }
            self.loadedText = disk
            editorText = disk
            conflictKey = nil
        case .conflict:
            conflictKey = key
        case .missing:
            conflictKey = nil
            handleMissingOpenNote()
        }
    }

    /// The open note's file is gone. With no unsaved text the editor is cleared silently; with
    /// unsaved text the text becomes a new note in the same repo, which is selected.
    private func handleMissingOpenNote() {
        guard let key = loadedKey else { return }
        if editorText == loadedText {
            selection = nil
            loadSelected()
        } else if let newKey = copyAsNewNote(editorText, in: key.repoID) {
            selection = newKey
            loadSelected()
        }
    }

    // MARK: - Started selections

    /// Takes a started to-do's selected text out of the note `key`. An outside change is applied first, as a poll
    /// does. A note that is not open is read, changed and written; the open note is changed in the editor (see
    /// `removeFromOpenNote`). A note that is missing is never created. Returns false when nothing was removed.
    func removeFromNote(_ key: NoteKey, _ selection: TaskSelection) -> Bool {
        checkFolder()
        if key == loadedKey { return removeFromOpenNote(key, selection) }
        do {
            let folder = try library.folder(for: key.repoID)
            let text = try folder.read(key.noteID)
            guard let kept = SelectionRemoval.removing(selection.text, range: selection.range, from: text) else { return false }
            try folder.write(key.noteID, text: kept)
        } catch {
            return false
        }
        refresh()
        return true
    }

    /// The open note: refused while it is in conflict. The editor text (it may hold unsaved edits) is changed, written,
    /// and then becomes the loaded text, with the pending save canceled. A failed write changes nothing in the editor.
    private func removeFromOpenNote(_ key: NoteKey, _ selection: TaskSelection) -> Bool {
        guard conflictKey == nil,
              let kept = SelectionRemoval.removing(selection.text, range: selection.range, from: editorText) else { return false }
        do {
            try library.folder(for: key.repoID).write(key.noteID, text: kept)
        } catch {
            return false
        }
        loadedText = kept
        editorText = kept
        debounce?.cancel()
        debounce = nil
        refresh()
        return true
    }

    // MARK: - Private

    /// The notes in the order the sidebar shows them: sections in order, notes in order.
    var orderedKeys: [NoteKey] {
        sections.flatMap { section in
            section.notes.map { NoteKey(repoID: section.repo.id, noteID: $0.id) }
        }
    }

    /// Re-reads the list from `source`, or from `library` when none is given. It touches no editor state, so it is
    /// safe while a note is open.
    func refresh(_ source: RepoNotesLibrary? = nil) {
        let current = source ?? library
        availableRepos = current.availableRepos
        sections = current.sections(matching: query)
        hasDailyRepo = DailyLocation.agenticRepo(in: current.repos)?.isAvailable == true
    }

    /// Reads the selected note into the editor. A note that cannot be read is deselected.
    func loadSelected() {
        autoSelectedKey = nil
        debounce?.cancel()
        debounce = nil
        conflictKey = nil
        guard let key = selection else {
            loadedKey = nil
            loadedText = nil
            editorText = ""
            return
        }
        do {
            let text = try library.folder(for: key.repoID).read(key.noteID)
            loadedKey = key
            loadedText = text
            editorText = text
        } catch {
            loadedKey = nil
            loadedText = nil
            editorText = ""
            selection = nil
            errorMessage = Strings.loadFailed
        }
    }
}
