import AgenticCore
import Foundation
import Observation

@MainActor
@Observable
final class SidePanelModel {
    let daily: TextFileModel
    private let repos: @MainActor () -> [Repo]
    private let defaults: UserDefaults
    @ObservationIgnored private var editors: [String: TextFileModel] = [:]
    private(set) var added: [URL]
    private(set) var sections: [RepoSection] = []
    @ObservationIgnored private var noteFiles: [NoteKey: URL] = [:]
    private var storedSelection: String?
    var isEnabled: Bool {
        didSet { defaults.set(isEnabled, forKey: SettingsKeys.sidePanelEnabled) }
    }
    var pinned = false
    var focusRequest = 0
    var hotKeyFailed = false
    var errorMessage: String?
    @ObservationIgnored var openDraft: @MainActor (TaskDraft) -> Void = { _ in }

    init(daily: TextFileModel, repos: @escaping @MainActor () -> [Repo], defaults: UserDefaults = .standard) {
        self.daily = daily
        self.repos = repos
        self.defaults = defaults
        isEnabled = defaults.object(forKey: SettingsKeys.sidePanelEnabled) == nil
            ? true
            : defaults.bool(forKey: SettingsKeys.sidePanelEnabled)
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
                                listed: files + Array(noteFiles.values))
    }

    func noteFile(_ key: NoteKey) -> URL? {
        noteFiles[key]
    }

    func refreshNotes() {
        let library = RepoNotesLibrary(repos: repos())
        sections = library.sections(matching: "")
        noteFiles = [:]
        for section in sections {
            guard let folder = try? library.folder(for: section.repo.id) else { continue }
            for note in section.notes {
                let file = SidePanelFiles.canonical(folder.fileURL(for: note.id))
                noteFiles[NoteKey(repoID: section.repo.id, noteID: note.id)] = file
            }
        }
    }

    func newNote() {
        let repos = repos()
        guard let repoID = SidePanelFiles.newNoteRepoID(selected: selectedURL, repos: repos) else {
            errorMessage = Strings.createFailed
            return
        }
        do {
            let folder = try RepoNotesLibrary(repos: repos).folder(for: repoID)
            let file = SidePanelFiles.canonical(folder.fileURL(for: try folder.create()))
            refreshNotes()
            select(file)
        } catch {
            errorMessage = Strings.createFailed
        }
    }

    var selectedEditor: TextFileModel? {
        selectedURL.map(editor(for:))
    }

    func canRemove(_ url: URL) -> Bool {
        added.contains { $0.path == SidePanelFiles.canonical(url).path }
    }

    func select(_ url: URL) {
        selectedEditor?.flush()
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
        if storedSelection == path {
            storedSelection = nil
            defaults.removeObject(forKey: SettingsKeys.sidePanelSelected)
        }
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
        guard let root, let draft = TaskDraft.fromSelection(
            text, root: root, repoID: isDaily ? nil : repo?.id, source: isDaily ? DailyLocation.source : file.path,
            choice: choice,
            removable: TaskSelection(place: .file(file), text: text, range: range, in: model.editorText)
        ) else {
            model.errorMessage = Strings.selectTextFirst
            return
        }
        openDraft(draft)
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
