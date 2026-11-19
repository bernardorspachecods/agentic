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
/// A note whose text equals the text last read or written is never written. A note this session
/// created and left blank is discarded when the selection moves away from it, when another note
/// is created, and on quit. A note that was already there is never discarded.
///
/// Outside changes: while the app is active the repos' stamps and availability are polled; the rule that decides
/// what an outside change does to the open note is `NoteSync` in Core.
@MainActor
@Observable
final class NotesModel {
    private static let saveDelay: Duration = .milliseconds(500)
    private static let pollInterval: Duration = .seconds(1)

    private let reposProvider: @MainActor () -> [Repo]
    private var library: RepoNotesLibrary
    private(set) var sections: [RepoSection] = []
    /// The repos whose folder exists now, in list order. Stored so the views that depend on it
    /// update when a repo's folder appears or disappears.
    private var availableRepos: [Repo] = []
    var query = "" {
        didSet { refresh() }
    }
    private(set) var selection: NoteKey?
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
    private var loadedKey: NoteKey?
    private var loadedText: String?
    /// The notes this session created. Only these are ever discarded for being blank.
    private var createdKeys: Set<NoteKey> = []
    private var debounce: Task<Void, Never>?
    private var pollTask: Task<Void, Never>?
    /// The stamps at the last check.
    private var snapshot: [NoteKey: Date] = [:]

    /// - Parameter repos: the current repository list; read at every check, so a change in Settings
    ///   shows in the sidebar.
    init(repos: @escaping @MainActor () -> [Repo]) {
        reposProvider = repos
        library = RepoNotesLibrary(repos: repos())
        refresh()
        snapshot = library.stamps()
    }

    isolated deinit {
        pollTask?.cancel()
    }

    /// The repo "New note" uses when none is named, or nil when the choice is not clear. It reads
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

    /// Saves pending text, then shows the note. A failed save keeps the current selection.
    func select(_ key: NoteKey?) {
        guard key != selection else { return }
        let previous = selection
        let pinned = conflictKey
        guard leaveOpenNote() else { return }
        selection = key
        loadSelected()
        discardBlank(previous, keep: pinned)
    }

    /// Creates a note in the repo, selects it and puts the cursor in the editor.
    func newNote(in repoID: String) {
        let previous = selection
        let pinned = conflictKey
        guard leaveOpenNote() else { return }
        do {
            let key = NoteKey(repoID: repoID, noteID: try library.folder(for: repoID).create())
            createdKeys.insert(key)
            refresh()
            selection = key
            loadSelected()
            editorFocused = true
            discardBlank(previous, keep: pinned)
        } catch {
            errorMessage = Strings.createFailed
        }
    }

    /// Creates a note in `newNoteRepoID`; nothing happens when there is none.
    func newNoteInCurrentRepo() {
        guard let repoID = newNoteRepoID else { return }
        newNote(in: repoID)
    }

    /// The Markdown for a pasted image, after saving it in the open note's repo; nil when the paste is
    /// text (the editor then pastes it as usual) or when saving failed (an error is shown).
    func markdownForPastedImage(_ pasteboard: NSPasteboard) -> String? {
        guard let key = selection, let source = ImagePaste.source(of: pasteboard) else { return nil }
        do {
            let folder = try library.folder(for: key.repoID)
            let path: String
            switch source {
            case .file(let url):
                path = try folder.importImage(from: url)
            case .imageData(let data):
                path = try folder.saveImage(data: data, fileExtension: "png")
            }
            return folder.markdownImage(forRelativePath: path)
        } catch {
            errorMessage = Strings.imageSaveFailed
            return nil
        }
    }

    /// Quit: leaves the open note the same way as any other move, then discards it if it is blank.
    /// The note is no longer in the editor when it is checked.
    func prepareToQuit() {
        let previous = selection
        let pinned = conflictKey
        guard leaveOpenNote() else { return }
        selection = nil
        loadSelected()
        discardBlank(previous, keep: pinned)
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
        createdKeys.remove(key)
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
    private func leaveOpenNote() -> Bool {
        guard let conflict = conflictKey else { return flushPendingSave() }
        return copyAsNewNote(editorText, in: conflict.repoID) != nil
    }

    /// Saves text as a new note in the repo and returns its key. A note left empty by a failed write
    /// is removed. On failure an error is shown and nil is returned.
    private func copyAsNewNote(_ text: String, in repoID: String) -> NoteKey? {
        do {
            let folder = try library.folder(for: repoID)
            let key = NoteKey(repoID: repoID, noteID: try folder.create())
            do {
                try folder.write(key.noteID, text: text)
            } catch {
                _ = try? folder.discardIfBlank(key.noteID)
                throw error
            }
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
    /// did, and the open note is read only when its own stamp changed.
    private func checkFolder() {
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

    // MARK: - Private

    /// The notes in the order the sidebar shows them: sections in order, notes in order.
    private var orderedKeys: [NoteKey] {
        sections.flatMap { section in
            section.notes.map { NoteKey(repoID: section.repo.id, noteID: $0.id) }
        }
    }

    /// Removes a note this session created and that was left blank. The note in the editor is never
    /// removed, nor the note whose disk version is kept by a conflict (`keep`); a note that cannot be
    /// removed stays in the list, without an error.
    private func discardBlank(_ key: NoteKey?, keep: NoteKey?) {
        guard let key, key != selection, key != keep, createdKeys.contains(key),
              (try? library.folder(for: key.repoID).discardIfBlank(key.noteID)) == true else { return }
        createdKeys.remove(key)
        refresh()
    }

    private func refresh() {
        availableRepos = library.availableRepos
        sections = library.sections(matching: query)
    }

    /// Reads the selected note into the editor. A note that cannot be read is deselected.
    private func loadSelected() {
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
