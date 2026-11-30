import AgenticCore
import AppKit
import Foundation
import Observation

/// Coordinates the Daily document: the one file `daily.md` at the root of the agentic repository. Views send
/// intents here and render what it publishes; they never touch the disk. The file is read and written through
/// `DailyFile`, and the rule for an outside change is `NoteSync`, the same rule the notes use.
///
/// Saving: the editor's text is written 0.5 s after the last edit, and right away on `flush()`. Nothing is
/// written until the owner types, and a text equal to the text last read or written is never written.
///
/// Outside changes: while the section is shown and the app is active the file's stamp is checked once per
/// second, and the file is read only when its stamp changed.
@MainActor
@Observable
final class DailyModel {
    /// What the section shows: the editor, or one quiet line that says why there is none.
    enum Status: Equatable {
        /// No repository named "agentic" is in the list, or its folder is gone.
        case noRepo
        /// The file exists but cannot be read as UTF-8 text. Nothing is written over it.
        case unreadable
        /// The editor shows the file.
        case ready
    }

    private static let saveDelay: Duration = .milliseconds(500)
    private static let pollInterval: Duration = .seconds(1)

    private let reposProvider: @MainActor () -> [Repo]
    /// The agentic repo, while its folder exists; nil otherwise.
    private(set) var repo: Repo?
    private var file: DailyFile?
    private(set) var status = Status.noRepo
    private(set) var editorText = ""
    /// True while an outside change and unsaved editor text wait for the owner's answer. Autosave is paused.
    private(set) var conflict = false
    var errorMessage: String?
    /// The text last read from or written to the file; nil when the file was missing at that point.
    private var loadedText: String?
    /// True once the editor text changed since the last read or write. A missing file is recreated by the
    /// next edit, so the check is on the edit, not on the text alone.
    private var edited = false
    /// The file's stamp at the last check or read.
    private var stamp: Date?
    private var debounce: Task<Void, Never>?
    private var pollTask: Task<Void, Never>?

    /// - Parameter repos: the current repository list; read at every check, so a change in Settings shows
    ///   on the next one.
    init(repos: @escaping @MainActor () -> [Repo]) {
        reposProvider = repos
        resolveLocation()
    }

    isolated deinit {
        pollTask?.cancel()
    }

    /// The folder of the agentic repo, where pasted images are saved and found; nil with no repo.
    var imageFolder: NotesFolder? {
        repo.flatMap { try? RepoNotesLibrary(repos: [$0]).folder(for: $0.id) }
    }

    // MARK: - Intents

    /// The editor reports every edit here. Ignored unless the editor shows the file.
    func editorTextChanged(_ text: String) {
        guard status == .ready, text != editorText else { return }
        editorText = text
        edited = true
        scheduleSave()
    }

    /// Writes the pending text now. Returns false when the write failed; the text stays in the editor.
    /// Nothing is written while a conflict is pending.
    @discardableResult
    func flush() -> Bool {
        cancelSave()
        guard status == .ready, !conflict, edited, let file else { return true }
        guard editorText != loadedText else {
            edited = false
            return true
        }
        do {
            try file.write(editorText)
            loadedText = editorText
            edited = false
            return true
        } catch {
            errorMessage = Strings.dailySaveFailed
            return false
        }
    }

    /// The Markdown for a pasted image, after saving it in the agentic repo's notes folder; nil when the
    /// paste is text (the editor then pastes it as usual) or when saving failed (an error is shown).
    func markdownForPastedImage(_ pasteboard: NSPasteboard) -> String? {
        guard status == .ready, let folder = imageFolder else { return nil }
        do {
            return try ImagePaste.markdown(from: pasteboard, into: { folder })
        } catch {
            errorMessage = Strings.imageSaveFailed
            return nil
        }
    }

    /// Conflict answer "Keep my version": the editor text replaces the file's text, and autosave resumes.
    func keepEditorVersion() {
        guard conflict, let file else { return }
        do {
            try file.write(editorText)
        } catch {
            errorMessage = Strings.dailySaveFailed
            return
        }
        loadedText = editorText
        edited = false
        conflict = false
    }

    /// Conflict answer "Use the disk version": the file's text replaces the editor text, and autosave resumes.
    func useDiskVersion() {
        guard conflict, let file else { return }
        do {
            let disk = try file.read()
            loadedText = disk
            editorText = disk ?? ""
            edited = false
            conflict = false
            cancelSave()
        } catch {
            errorMessage = Strings.dailyLoadFailed
        }
    }

    /// Starts watching the file: checks at once, then once per poll interval. Called when the section is
    /// shown and the app becomes active.
    func resumeWatch() {
        check()
        guard pollTask == nil else { return }
        pollTask = Task { [weak self] in
            while true {
                try? await Task.sleep(for: Self.pollInterval)
                guard !Task.isCancelled, let self else { return }
                self.check()
            }
        }
    }

    /// Stops watching. Called when the section is hidden and when the app resigns active.
    func pauseWatch() {
        pollTask?.cancel()
        pollTask = nil
    }

    // MARK: - Location

    /// Finds the agentic repo again, since the list can change. A move to another file saves the open text
    /// first, then loads the new file.
    private func resolveLocation() {
        let found = DailyLocation.agenticRepo(in: reposProvider()).flatMap { $0.isAvailable ? $0 : nil }
        repo = found
        let url = found.map(DailyLocation.fileURL(for:))
        guard url != file?.url else { return }
        flush()
        file = url.map { DailyFile(url: $0) }
        loadFromDisk()
    }

    /// Reads the file into the editor. A missing file is an empty document; a file that cannot be read
    /// shows the unreadable line and is never written.
    private func loadFromDisk() {
        cancelSave()
        conflict = false
        edited = false
        guard let file else {
            status = .noRepo
            editorText = ""
            loadedText = nil
            stamp = nil
            return
        }
        stamp = file.stamp()
        do {
            loadedText = try file.read()
            editorText = loadedText ?? ""
            status = .ready
        } catch {
            loadedText = nil
            editorText = ""
            status = .unreadable
        }
    }

    // MARK: - Outside changes

    /// One check. It finds the repo again and reads the stamp; the file is read only when the stamp moved.
    private func check() {
        resolveLocation()
        guard let file else { return }
        let current = file.stamp()
        guard current != stamp else { return }
        stamp = current
        syncWithDisk(file)
    }

    /// Applies `NoteSync` to the editor text after the file's stamp changed.
    private func syncWithDisk(_ file: DailyFile) {
        let disk: String?
        do {
            disk = try file.read()
        } catch {
            status = .unreadable
            return
        }
        status = .ready
        switch NoteSync.decide(loaded: loadedText ?? "", editor: editorText, disk: disk) {
        case .unchanged:
            return
        case .reload, .converged:
            guard let disk else { return }
            loadedText = disk
            editorText = disk
            edited = false
            conflict = false
            cancelSave()
        case .conflict:
            conflict = true
            cancelSave()
        case .missing:
            // The file is gone: keep the editor text. The next edit writes it again, which recreates the file.
            loadedText = nil
            conflict = false
        }
    }

    /// Takes a started to-do's selected text out of the Daily file at `url`. An outside change is applied first. Refused
    /// unless the editor shows that file, it is not in conflict and it exists. The editor text (it may hold unsaved
    /// edits) is changed and written, then becomes the loaded text, as `keepEditorVersion` does.
    func removeSelection(_ selection: TaskSelection, in url: URL) -> Bool {
        check()
        guard status == .ready, !conflict, let file, file.url == url, file.stamp() != nil,
              let kept = SelectionRemoval.removing(selection.text, range: selection.range, from: editorText) else { return false }
        do {
            try file.write(kept)
        } catch {
            return false
        }
        loadedText = kept
        editorText = kept
        edited = false
        cancelSave()
        return true
    }

    // MARK: - Private

    private func scheduleSave() {
        debounce?.cancel()
        debounce = Task { [weak self] in
            try? await Task.sleep(for: Self.saveDelay)
            guard !Task.isCancelled else { return }
            self?.flush()
        }
    }

    private func cancelSave() {
        debounce?.cancel()
        debounce = nil
    }
}
