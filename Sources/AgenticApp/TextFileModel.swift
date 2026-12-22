import AgenticCore
import AppKit
import Foundation
import Observation

@MainActor
@Observable
final class TextFileModel {
    enum Status: Equatable {
        case noFile
        case missing
        case unreadable
        case ready
    }

    private static let saveDelay: Duration = .milliseconds(500)
    private static let pollInterval: Duration = .seconds(1)

    private let locate: @MainActor () -> URL?
    private let repos: @MainActor () -> [Repo]
    private let recreatesMissing: Bool
    private(set) var url: URL?
    private(set) var status = Status.noFile
    private(set) var editorText = ""
    private(set) var conflict = false {
        didSet {
            if !conflict { copiedDiskText = nil }
        }
    }
    var errorMessage: String?
    private var loadedText: String?
    private var edited = false
    private var copiedDiskText: String?
    private var stamp: Date?
    private var debounce: Task<Void, Never>?
    private var pollTask: Task<Void, Never>?
    private var watchers = 0

    init(locate: @escaping @MainActor () -> URL?, repos: @escaping @MainActor () -> [Repo], recreatesMissing: Bool) {
        self.locate = locate
        self.repos = repos
        self.recreatesMissing = recreatesMissing
        follow()
    }

    isolated deinit {
        pollTask?.cancel()
    }

    var holdsUnsavedText: Bool {
        NoteSync.holdsUnsaved(loaded: loadedText, editor: editorText, edited: edited)
    }

    var fileExists: Bool {
        url.map { TextFile(url: $0).stamp() != nil } ?? false
    }

    var imageFolder: NotesFolder? {
        guard let url, let repo = SidePanelFiles.repoRoot(for: url, in: repos()) else { return nil }
        return try? RepoNotesLibrary(repos: [repo]).folder(for: repo.id)
    }

    func editorTextChanged(_ text: String) {
        guard status == .ready, text != editorText else { return }
        editorText = text
        edited = true
        scheduleSave()
    }

    @discardableResult
    func flush() -> Bool {
        cancelSave()
        guard status == .ready, !conflict, edited, let url else { return true }
        let file = TextFile(url: url)
        let disk: String?
        do {
            disk = try file.read()
        } catch {
            status = .unreadable
            return false
        }
        switch NoteSync.save(loaded: loadedText, editor: editorText, disk: disk, recreatesMissing: recreatesMissing) {
        case .unchanged:
            edited = false
        case .converged:
            loadedText = editorText
            edited = false
        case .write:
            return write(editorText, to: file)
        case .conflict:
            conflict = true
        case .gone:
            return noteVanished()
        }
        return true
    }

    func markdownForPastedImage(_ pasteboard: NSPasteboard) -> String? {
        guard status == .ready, let folder = imageFolder else { return nil }
        do {
            return try ImagePaste.markdown(from: pasteboard, into: { folder })
        } catch {
            errorMessage = Strings.imageSaveFailed
            return nil
        }
    }

    func keepEditorVersion() {
        guard conflict, let url else { return }
        let file = TextFile(url: url)
        let disk: String?
        do {
            disk = try file.read()
        } catch {
            errorMessage = Strings.fileLoadFailed
            return
        }
        if disk == nil, !recreatesMissing {
            check()
            return
        }
        if let disk, NoteSync.savesCopy(discarded: disk, keeping: editorText, copied: copiedDiskText,
                                        isRepoNote: isRepoNote) {
            guard saveAsNewNote(disk) else { return }
            copiedDiskText = disk
        }
        guard write(editorText, to: file) else { return }
        conflict = false
    }

    func useDiskVersion() {
        guard conflict, let url else { return }
        do {
            let disk = try TextFile(url: url).read()
            if NoteSync.savesCopy(discarded: editorText, keeping: disk, copied: nil, isRepoNote: isRepoNote),
               !saveAsNewNote(editorText) { return }
            loadedText = disk
            editorText = disk ?? ""
            edited = false
            conflict = false
            cancelSave()
        } catch {
            errorMessage = Strings.fileLoadFailed
        }
    }

    @discardableResult
    func syncAndSave() -> Bool {
        check()
        flush()
        return !holdsUnsavedText
    }

    func keepText() -> Bool {
        syncAndSave()
        if conflict, isRepoNote { useDiskVersion() }
        return !holdsUnsavedText
    }

    func startWatching() {
        watchers += 1
        guard pollTask == nil else { return }
        check()
        pollTask = Task { [weak self] in
            while true {
                try? await Task.sleep(for: Self.pollInterval)
                guard !Task.isCancelled, let self else { return }
                self.check()
            }
        }
    }

    func stopWatching() {
        guard watchers > 0 else { return }
        watchers -= 1
        guard watchers == 0 else { return }
        pollTask?.cancel()
        pollTask = nil
    }

    func removeSelection(_ selection: TaskSelection, in url: URL) -> Bool {
        check()
        guard status == .ready, !conflict, let current = self.url,
              current == SidePanelFiles.canonical(url), TextFile(url: current).stamp() != nil,
              let kept = SelectionRemoval.removing(selection.text, range: selection.range, from: editorText) else { return false }
        do {
            try TextFile(url: current).write(kept)
        } catch {
            return false
        }
        loadedText = kept
        editorText = kept
        edited = false
        cancelSave()
        return true
    }

    private var isRepoNote: Bool {
        guard let url else { return false }
        return SidePanelFiles.isRepoNote(url, in: repos())
    }

    private func noteVanished() -> Bool {
        guard status != .missing else { return true }
        if holdsUnsavedText, let url, SidePanelFiles.repoRoot(for: url, in: repos())?.isAvailable == false {
            errorMessage = Strings.saveFailed
            return false
        }
        if NoteSync.savesCopyWhenGone(loaded: loadedText, editor: editorText, isRepoNote: isRepoNote) {
            guard saveAsNewNote(editorText) else { return false }
            edited = false
        }
        cancelSave()
        if !holdsUnsavedText {
            editorText = ""
            edited = false
        }
        status = .missing
        loadedText = nil
        return true
    }

    private func saveAsNewNote(_ text: String) -> Bool {
        guard let url, let repo = SidePanelFiles.repoRoot(for: url, in: repos()),
              let folder = try? RepoNotesLibrary(repos: [repo]).folder(for: repo.id) else {
            errorMessage = Strings.saveFailed
            return false
        }
        do {
            _ = try folder.create(text: text, excluding: url.deletingPathExtension().lastPathComponent)
        } catch {
            errorMessage = Strings.saveFailed
            return false
        }
        return true
    }

    private func write(_ text: String, to file: TextFile) -> Bool {
        do {
            try file.write(text)
        } catch {
            errorMessage = Strings.fileSaveFailed
            return false
        }
        loadedText = text
        edited = false
        return true
    }

    private func follow() {
        let next = locate().map { SidePanelFiles.canonical($0) }
        guard next != url else { return }
        flush()
        guard !conflict, !holdsUnsavedText else { return }
        url = next
        load()
    }

    private func load() {
        cancelSave()
        conflict = false
        edited = false
        guard let url else {
            status = .noFile
            editorText = ""
            loadedText = nil
            stamp = nil
            return
        }
        let file = TextFile(url: url)
        stamp = file.stamp()
        do {
            let text = try file.read()
            loadedText = text
            editorText = text ?? ""
            status = text == nil && !recreatesMissing ? .missing : .ready
        } catch {
            loadedText = nil
            editorText = ""
            status = .unreadable
        }
    }

    private func check() {
        follow()
        guard let url else { return }
        let file = TextFile(url: url)
        let current = file.stamp()
        guard current != stamp else { return }
        stamp = current
        syncWithDisk(file)
    }

    private func syncWithDisk(_ file: TextFile) {
        let disk: String?
        do {
            disk = try file.read()
        } catch {
            status = .unreadable
            return
        }
        guard let disk else {
            conflict = false
            if recreatesMissing {
                status = .ready
                loadedText = nil
            } else {
                _ = noteVanished()
            }
            return
        }
        status = .ready
        switch NoteSync.decide(loaded: loadedText ?? "", editor: editorText, disk: disk) {
        case .unchanged, .missing:
            loadedText = disk
        case .reload, .converged:
            loadedText = disk
            editorText = disk
            edited = false
            conflict = false
            cancelSave()
        case .conflict:
            conflict = true
            cancelSave()
        }
    }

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
