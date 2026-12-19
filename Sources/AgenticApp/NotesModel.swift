import AgenticCore
import AppKit
import Foundation
import Observation

@MainActor
@Observable
final class NotesModel {
    private static let saveDelay: Duration = .milliseconds(500)
    private static let pollInterval: Duration = .seconds(1)

    let reposProvider: @MainActor () -> [Repo]
    let daily: TextFileModel
    private(set) var library: RepoNotesLibrary
    private(set) var sections: [RepoSection] = []
    private(set) var availableRepos: [Repo] = []
    private(set) var hasDailyRepo = false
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
    var autoSelectedKey: NoteKey?
    var searchSaved: SearchSelection.Saved?
    private(set) var editorText = ""
    var editorFocused = false
    var errorMessage: String?
    private(set) var pendingDeletion: PendingDeletion?

    struct PendingDeletion {
        let key: NoteKey
        let note: String
        let repo: String
    }
    private(set) var conflictKey: NoteKey?

    private(set) var loadedKey: NoteKey?
    private var loadedText: String?
    private var debounce: Task<Void, Never>?
    private var pollTask: Task<Void, Never>?
    private var snapshot: [NoteKey: Date] = [:]

    init(repos: @escaping @MainActor () -> [Repo], daily: TextFileModel) {
        self.daily = daily
        reposProvider = repos
        library = RepoNotesLibrary(repos: repos())
        refresh()
        snapshot = library.stamps()
    }

    isolated deinit {
        pollTask?.cancel()
    }

    var newNoteRepoID: String? {
        _ = availableRepos
        return library.repoIDForNewNote(selection: selection)
    }

    var imageFolder: NotesFolder? {
        selection.flatMap { try? library.folder(for: $0.repoID) }
    }

    func select(_ key: NoteKey?) {
        guard key != selection || dailySelected else { return }
        guard leaveDaily(), leaveOpenNote() else { return }
        selection = key
        loadSelected()
    }

    func newNote(in repoID: String) {
        guard leaveDaily(), leaveOpenNote() else { return }
        do {
            selectCreated(try createNoteFile(in: repoID, text: ""))
        } catch {
            errorMessage = Strings.createFailed
        }
    }

    func selectCreated(_ key: NoteKey) {
        refresh()
        selection = key
        loadSelected()
        editorFocused = true
    }

    func markdownForPastedImage(_ pasteboard: NSPasteboard) -> String? {
        guard let key = selection else { return nil }
        do {
            return try ImagePaste.markdown(from: pasteboard, into: { try library.folder(for: key.repoID) })
        } catch {
            errorMessage = Strings.imageSaveFailed
            return nil
        }
    }

    func prepareToQuit() {
        _ = leaveOpenNote()
    }

    func editorTextChanged(_ text: String) {
        editorText = text
        if text == loadedText {
            debounce?.cancel()
            debounce = nil
        } else {
            scheduleSave()
        }
    }

    func requestDelete(_ key: NoteKey) {
        guard let repo = library.repos.first(where: { $0.id == key.repoID }),
              let stamps = try? library.folder(for: key.repoID).stamps(),
              stamps[key.noteID] != nil else { return }
        pendingDeletion = PendingDeletion(key: key, note: key.noteID, repo: repo.name)
    }

    func deleteSelected() {
        guard let selection else { return }
        requestDelete(selection)
    }

    func confirmDelete() {
        guard let pending = pendingDeletion else { return }
        pendingDeletion = nil
        delete(pending.key)
    }

    func cancelDelete() {
        pendingDeletion = nil
    }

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

    func pauseFolderWatch() {
        pollTask?.cancel()
        pollTask = nil
    }

    @discardableResult
    func flushPendingSave() -> Bool {
        debounce?.cancel()
        debounce = nil
        guard conflictKey == nil, let key = loadedKey else { return true }
        do {
            let folder = try library.folder(for: key.repoID)
            switch NoteSync.save(loaded: loadedText, editor: editorText, disk: try diskText(folder, key.noteID), recreatesMissing: false) {
            case .unchanged:
                break
            case .converged:
                loadedText = editorText
            case .write:
                try folder.write(key.noteID, text: editorText)
                loadedText = editorText
                refresh()
            case .conflict:
                conflictKey = key
                return false
            case .gone:
                handleMissingOpenNote()
                return loadedKey != key
            }
            return true
        } catch {
            errorMessage = Strings.saveFailed
            return false
        }
    }

    private func diskText(_ folder: NotesFolder, _ id: String) throws -> String? {
        do {
            return try folder.read(id)
        } catch NotesError.unknownNote(_) {
            return nil
        }
    }

    func leaveOpenNote() -> Bool {
        guard let conflict = conflictKey else { return flushPendingSave() }
        return copyAsNewNote(editorText, in: conflict.repoID) != nil
    }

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

    private func scheduleSave() {
        debounce?.cancel()
        debounce = Task { [weak self] in
            try? await Task.sleep(for: Self.saveDelay)
            guard !Task.isCancelled else { return }
            self?.flushPendingSave()
        }
    }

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

    var orderedKeys: [NoteKey] {
        sections.flatMap { section in
            section.notes.map { NoteKey(repoID: section.repo.id, noteID: $0.id) }
        }
    }

    func refresh(_ source: RepoNotesLibrary? = nil) {
        let current = source ?? library
        availableRepos = current.availableRepos
        sections = current.sections(matching: query)
        hasDailyRepo = DailyLocation.agenticRepo(in: current.repos)?.isAvailable == true
    }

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
