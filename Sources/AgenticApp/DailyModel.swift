import AgenticCore
import AppKit
import Foundation
import Observation

@MainActor
@Observable
final class DailyModel {
    enum Status: Equatable {
        case noRepo
        case unreadable
        case ready
    }

    private static let saveDelay: Duration = .milliseconds(500)
    private static let pollInterval: Duration = .seconds(1)

    private let reposProvider: @MainActor () -> [Repo]
    private(set) var repo: Repo?
    private var file: DailyFile?
    private(set) var status = Status.noRepo
    private(set) var editorText = ""
    private(set) var conflict = false
    var errorMessage: String?
    private var loadedText: String?
    private var edited = false
    private var stamp: Date?
    private var debounce: Task<Void, Never>?
    private var pollTask: Task<Void, Never>?

    init(repos: @escaping @MainActor () -> [Repo]) {
        reposProvider = repos
        resolveLocation()
    }

    isolated deinit {
        pollTask?.cancel()
    }

    var imageFolder: NotesFolder? {
        repo.flatMap { try? RepoNotesLibrary(repos: [$0]).folder(for: $0.id) }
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

    func pauseWatch() {
        pollTask?.cancel()
        pollTask = nil
    }

    private func resolveLocation() {
        let found = DailyLocation.agenticRepo(in: reposProvider()).flatMap { $0.isAvailable ? $0 : nil }
        repo = found
        let url = found.map(DailyLocation.fileURL(for:))
        guard url != file?.url else { return }
        flush()
        file = url.map { DailyFile(url: $0) }
        loadFromDisk()
    }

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

    private func check() {
        resolveLocation()
        guard let file else { return }
        let current = file.stamp()
        guard current != stamp else { return }
        stamp = current
        syncWithDisk(file)
    }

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
            loadedText = nil
            conflict = false
        }
    }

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
