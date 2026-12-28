import AgenticCore
import Foundation
import Observation

private struct NotesState: Equatable {
    let repos: [Repo]
    let available: [Repo]
    let stamps: [NoteKey: Date]

    init(_ library: RepoNotesLibrary) {
        repos = library.repos
        available = library.availableRepos
        stamps = library.stamps()
    }
}

@MainActor
@Observable
final class SidePanelModel {
    private static let pollInterval: Duration = .seconds(1)

    struct PendingNoteDeletion {
        let key: NoteKey
        let repo: String
    }

    let daily: TextFileModel
    private let repos: @MainActor () -> [Repo]
    private let defaults: UserDefaults
    @ObservationIgnored private var editors: [String: TextFileModel] = [:]
    private(set) var added: [URL]
    private(set) var sections: [RepoSection] = []
    private var noteFiles: [NoteKey: URL] = [:]
    @ObservationIgnored private var notesState: NotesState?
    @ObservationIgnored private var pollTask: Task<Void, Never>?
    private var storedSelection: String?
    var isEnabled: Bool {
        didSet { defaults.set(isEnabled, forKey: SettingsKeys.sidePanelEnabled) }
    }
    var pinned = false
    var isSidebarHidden: Bool {
        didSet { defaults.set(isSidebarHidden, forKey: SettingsKeys.sidePanelSidebarHidden) }
    }
    var focusRequest = 0
    var browsingByKeyboard = false
    var hotKeyFailed = false
    var errorMessage: String?
    var panelErrorMessage: String?
    private(set) var pendingNoteDeletion: PendingNoteDeletion?
    @ObservationIgnored var openDraft: @MainActor (TaskDraft) -> Void = { _ in }

    init(daily: TextFileModel, repos: @escaping @MainActor () -> [Repo], defaults: UserDefaults = .standard) {
        self.daily = daily
        self.repos = repos
        self.defaults = defaults
        isEnabled = defaults.object(forKey: SettingsKeys.sidePanelEnabled) == nil
            ? true
            : defaults.bool(forKey: SettingsKeys.sidePanelEnabled)
        isSidebarHidden = defaults.bool(forKey: SettingsKeys.sidePanelSidebarHidden)
        added = (defaults.stringArray(forKey: SettingsKeys.sidePanelAdded) ?? [])
            .map { SidePanelFiles.canonical(URL(fileURLWithPath: $0)) }
        storedSelection = defaults.string(forKey: SettingsKeys.sidePanelSelected)
        refreshNotes()
    }

    var files: [URL] {
        SidePanelFiles.list(daily: daily.url, added: added)
    }

    var selectedURL: URL? {
        SidePanelFiles.selected(stored: storedSelection.map { URL(fileURLWithPath: $0) },
                                listed: SidePanelFiles.all(files: files, sections: sections, noteFiles: noteFiles))
    }

    func noteFile(_ key: NoteKey) -> URL? {
        noteFiles[key]
    }

    func refreshNotes() {
        apply(RepoNotesLibrary(repos: repos()))
    }

    func createNote(in repoID: String, text: String) -> String? {
        let excluded = selectedNoteID(in: repoID)
        let id: String
        do {
            id = try RepoNotesLibrary(repos: repos()).folder(for: repoID).create(text: text, excluding: excluded)
        } catch {
            return Strings.createFailed
        }
        refreshNotes()
        if let file = noteFile(NoteKey(repoID: repoID, noteID: id)) {
            if editors[file.path]?.keepText() == true { editors[file.path] = nil }
            browsingByKeyboard = false
            select(file)
        }
        return nil
    }

    func requestDeleteNote(_ key: NoteKey) {
        guard noteFiles[key] != nil, let repo = repos().first(where: { $0.id == key.repoID }) else { return }
        pendingNoteDeletion = PendingNoteDeletion(key: key, repo: repo.name)
    }

    func confirmDeleteNote() {
        guard let pending = pendingNoteDeletion else { return }
        pendingNoteDeletion = nil
        deleteNote(pending.key)
    }

    func cancelDeleteNote() {
        pendingNoteDeletion = nil
    }

    private func deleteNote(_ key: NoteKey) {
        guard let file = noteFiles[key] else {
            refreshNotes()
            return
        }
        let model = editor(for: file)
        guard model.flush(), !model.conflict, model.status != .unreadable else {
            panelErrorMessage = Strings.deleteFailed
            return
        }
        if model.status == .ready {
            do {
                try RepoNotesLibrary(repos: repos()).folder(for: key.repoID).delete(key.noteID)
            } catch {
                panelErrorMessage = Strings.deleteFailed
                return
            }
        }
        editors[file.path] = nil
        forgetSelection(at: file.path)
        refreshNotes()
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

    private func checkFolder() {
        let library = RepoNotesLibrary(repos: repos())
        guard NotesState(library) != notesState else { return }
        apply(library)
    }

    private func apply(_ library: RepoNotesLibrary) {
        var listed = library.sections()
        var files = library.noteFiles(in: listed)
        let dropped = Set(noteFiles.values).subtracting(files.values).compactMap { editors[$0.path] }
        if !dropped.isEmpty {
            for model in dropped where !model.syncAndSave() && !model.conflict {
                panelErrorMessage = Strings.saveFailed
            }
            listed = library.sections()
            files = library.noteFiles(in: listed)
        }
        sections = listed
        noteFiles = files
        notesState = NotesState(library)
    }

    private func selectedNoteID(in repoID: String) -> String? {
        guard let url = selectedURL else { return nil }
        return noteFiles.first { $0.key.repoID == repoID && $0.value.path == url.path }?.key.noteID
    }

    func beginNewNote() {
        let repoID = SidePanelFiles.newNoteRepoID(selected: selectedURL, repos: repos())
        openDraft(TaskDraft(
            repoID: repoID, body: "", source: TaskDraft.manualSource, choice: .note
        ))
    }

    var selectedEditor: TextFileModel? {
        selectedURL.map(editor(for:))
    }

    func canRemove(_ url: URL) -> Bool {
        added.contains { $0.path == SidePanelFiles.canonical(url).path }
    }

    func select(_ url: URL) {
        if let editor = selectedEditor,
           NoteSync.holdsSelection(saved: editor.flush(), fileExists: editor.fileExists) { return }
        let path = SidePanelFiles.canonical(url).path
        storedSelection = path
        defaults.set(path, forKey: SettingsKeys.sidePanelSelected)
    }

    func add(_ url: URL) {
        let file = SidePanelFiles.canonical(url)
        guard !files.contains(file) else { return }
        added.append(file)
        persistAdded()
    }

    func remove(_ url: URL) {
        let path = SidePanelFiles.canonical(url).path
        guard canRemove(url) else { return }
        added.removeAll { $0.path == path }
        persistAdded()
        forgetSelection(at: path)
    }

    private func forgetSelection(at path: String) {
        guard storedSelection == path else { return }
        storedSelection = nil
        defaults.removeObject(forKey: SettingsKeys.sidePanelSelected)
    }

    func editor(for url: URL) -> TextFileModel {
        let file = SidePanelFiles.canonical(url)
        if file == daily.url { return daily }
        if let existing = editors[file.path] { return existing }
        let model = TextFileModel(locate: { file }, repos: repos, recreatesMissing: false)
        editors[file.path] = model
        return model
    }

    func addSelection(in url: URL, choice: AddTaskChoice, text: String, range: NSRange) {
        let file = SidePanelFiles.canonical(url)
        let model = editor(for: file)
        let isDaily = file == daily.url
        let repo = isDaily ? DailyLocation.agenticRepo(in: repos()) : SidePanelFiles.containingRepo(for: file, in: repos())
        let root = isDaily ? repo.map { URL(fileURLWithPath: $0.path) } : file.deletingLastPathComponent()
        let named = HeadingRepo.match(in: model.editorText, at: range.location, repos: repos().filter(\.isAvailable))
        let repoID = named?.id ?? (isDaily ? nil : repo?.id)
        guard let root, let draft = TaskDraft.fromSelection(
            text, root: root, repoID: repoID, source: isDaily ? DailyLocation.source : file.path,
            choice: choice,
            removable: TaskSelection(place: .file(file), text: text, range: range, in: model.editorText)
        ) else {
            model.errorMessage = Strings.selectTextFirst
            return
        }
        openDraft(draft)
    }

    func keepAllText() -> Bool {
        ([daily] + editors.values).map { $0.keepText() }.allSatisfy { $0 }
    }

    func flushAll() {
        daily.flush()
        for model in editors.values {
            model.flush()
        }
    }

    private func persistAdded() {
        defaults.set(added.map(\.path), forKey: SettingsKeys.sidePanelAdded)
    }
}
