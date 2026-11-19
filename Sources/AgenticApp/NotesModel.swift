import AgenticCore
import AppKit
import Foundation
import Observation

/// Coordinates the notes window. Views send intents here and render what it publishes; views
/// never touch the disk. Every disk operation goes through `NotesFolder`.
///
/// Saving rule: the editor's text is written 0.5 s after the last edit, and immediately before
/// the selection changes, a note is created or deleted, or the app resigns active or quits.
/// A note whose text equals the text last read or written is never written. A note left blank
/// is discarded when the selection moves away from it, when a new note is created, and on quit.
///
/// Outside changes: while the app is active the folder's stamps are polled; the rule that
/// decides what an outside change does to the open note is `NoteSync` in Core.
@MainActor
@Observable
final class NotesModel {
    private static let saveDelay: Duration = .milliseconds(500)
    private static let pollInterval: Duration = .seconds(1)

    let folder: NotesFolder
    private(set) var notes: [NoteSummary] = []
    var query = "" {
        didSet { refresh() }
    }
    private(set) var selection: String?
    private(set) var editorText = ""
    var editorFocused = false
    var errorMessage: String?
    /// The open note, while it has an outside change and unsaved editor text. Its autosave is paused.
    private(set) var conflictID: String?

    /// The note whose text is in the editor, and the text last read from or written to it.
    private var loadedID: String?
    private var loadedText: String?
    private var debounce: Task<Void, Never>?
    private var pollTask: Task<Void, Never>?
    /// The folder's stamps at the last check.
    private var snapshot: [String: Date] = [:]

    init(folder: NotesFolder = NotesFolder(root: NotesFolder.defaultURL)) {
        self.folder = folder
        refresh()
        snapshot = (try? folder.stamps()) ?? [:]
    }

    isolated deinit {
        pollTask?.cancel()
    }

    /// Resolves the images of the notes folder for the editor.
    var imageProvider: NoteImageProvider {
        NoteImageProvider(folder: folder)
    }

    // MARK: - Intents

    /// Saves pending text, then shows the note. A failed save keeps the current selection.
    func select(_ id: String?) {
        guard id != selection else { return }
        let previous = selection
        let pinned = conflictID
        guard leaveOpenNote() else { return }
        selection = id
        loadSelected()
        discardBlank(previous, keep: pinned)
    }

    /// Creates a note, selects it and puts the cursor in the editor.
    func newNote() {
        let previous = selection
        let pinned = conflictID
        guard leaveOpenNote() else { return }
        do {
            let id = try folder.create()
            refresh()
            selection = id
            loadSelected()
            editorFocused = true
            discardBlank(previous, keep: pinned)
        } catch {
            errorMessage = Strings.createFailed
        }
    }

    /// The Markdown for a pasted image, after saving it in the notes folder; nil when the paste is
    /// text (the editor then pastes it as usual) or when saving failed (an error is shown).
    func markdownForPastedImage(_ pasteboard: NSPasteboard) -> String? {
        guard let source = ImagePaste.source(of: pasteboard) else { return nil }
        do {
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
        let pinned = conflictID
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

    /// Moves a note to the Trash. If it was selected, the note now in its place is selected.
    func delete(_ id: String) {
        guard id == selection ? leaveOpenNote() : flushPendingSave() else { return }
        let index = notes.firstIndex { $0.id == id }
        do {
            try folder.delete(id)
        } catch {
            errorMessage = Strings.deleteFailed
            return
        }
        refresh()
        guard id == selection else { return }
        if let index, notes.indices.contains(index) {
            selection = notes[index].id
        } else {
            selection = nil
        }
        loadSelected()
    }

    func deleteSelected() {
        guard let selection else { return }
        delete(selection)
    }

    /// Conflict answer "Manter a minha versão": the editor text replaces the disk text, and autosave resumes.
    func keepEditorVersion() {
        guard let id = conflictID, id == loadedID else { return }
        do {
            try folder.write(id, text: editorText)
        } catch {
            errorMessage = Strings.saveFailed
            return
        }
        loadedText = editorText
        conflictID = nil
        refresh()
    }

    /// Conflict answer "Usar a do disco": the editor text is first saved as a new note, then the
    /// disk text is shown and autosave resumes. Nothing is lost if either step fails.
    func useDiskVersion() {
        guard let id = conflictID, id == loadedID, copyAsNewNote(editorText) != nil else { return }
        do {
            let disk = try folder.read(id)
            loadedText = disk
            editorText = disk
            conflictID = nil
        } catch {
            errorMessage = Strings.loadFailed
        }
    }

    /// Starts watching the folder: checks at once, then once per poll interval. Called when the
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
        guard conflictID == nil, let id = loadedID, let loadedText, editorText != loadedText else { return true }
        do {
            try folder.write(id, text: editorText)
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
    /// note and the disk version stays as the outside program wrote it. Returns false when the
    /// text could not be saved; the note then stays open.
    private func leaveOpenNote() -> Bool {
        guard conflictID != nil else { return flushPendingSave() }
        return copyAsNewNote(editorText) != nil
    }

    /// Saves text as a new note and returns its id. A note left empty by a failed write is removed.
    /// On failure an error is shown and nil is returned.
    private func copyAsNewNote(_ text: String) -> String? {
        do {
            let id = try folder.create()
            do {
                try folder.write(id, text: text)
            } catch {
                _ = try? folder.discardIfBlank(id)
                throw error
            }
            refresh()
            return id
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

    /// One poll. It reads only the folder's stamps; the list refreshes when they changed, and the
    /// open note is read only when its own stamp changed.
    private func checkFolder() {
        guard let current = try? folder.stamps(), current != snapshot else { return }
        let previous = snapshot
        snapshot = current
        refresh()
        guard let id = selection, previous[id] != current[id] else { return }
        syncOpenNote(id)
    }

    /// Applies `NoteSync` to the open note after its file changed on disk.
    private func syncOpenNote(_ id: String) {
        guard id == loadedID, let loadedText else { return }
        let disk = try? folder.read(id)
        switch NoteSync.decide(loaded: loadedText, editor: editorText, disk: disk) {
        case .unchanged:
            return
        case .reload, .converged:
            guard let disk else { return }
            self.loadedText = disk
            editorText = disk
            conflictID = nil
        case .conflict:
            conflictID = id
        case .missing:
            conflictID = nil
            handleMissingOpenNote()
        }
    }

    /// The open note's file is gone. With no unsaved text the editor is cleared silently; with
    /// unsaved text the text becomes a new note, which is selected.
    private func handleMissingOpenNote() {
        if editorText == loadedText {
            selection = nil
            loadSelected()
        } else if let newID = copyAsNewNote(editorText) {
            selection = newID
            loadSelected()
        }
    }

    // MARK: - Private

    /// Removes a note that was left blank. The note in the editor is never removed, nor the note
    /// whose disk version is kept by a conflict (`keep`); a note that cannot be removed stays in the
    /// list, without an error.
    private func discardBlank(_ id: String?, keep: String?) {
        guard let id, id != selection, id != keep, (try? folder.discardIfBlank(id)) == true else { return }
        refresh()
    }

    private func refresh() {
        do {
            notes = try folder.search(query)
        } catch {
            notes = []
            errorMessage = Strings.listFailed
        }
    }

    /// Reads the selected note into the editor. A note that cannot be read is deselected.
    private func loadSelected() {
        debounce?.cancel()
        debounce = nil
        conflictID = nil
        guard let id = selection else {
            loadedID = nil
            loadedText = nil
            editorText = ""
            return
        }
        do {
            let text = try folder.read(id)
            loadedID = id
            loadedText = text
            editorText = text
        } catch {
            loadedID = nil
            loadedText = nil
            editorText = ""
            selection = nil
            errorMessage = Strings.loadFailed
        }
    }
}
