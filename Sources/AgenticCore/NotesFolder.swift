import Foundation

public struct NotesFolder: Sendable {
    public let root: URL
    let scheme: NoteScheme
    let now: @Sendable () -> Date

    public init(root: URL, scheme: NoteScheme = .timestamped, now: @escaping @Sendable () -> Date = { Date() }) {
        self.root = root
        self.scheme = scheme
        self.now = now
    }

    public func list() throws -> [NoteSummary] {
        let summaries = try noteFiles().map { note in
            let text = (try? String(contentsOf: note.file, encoding: .utf8)) ?? ""
            return NoteSummary(id: note.id, title: scheme.title(id: note.id, text: text), modified: Self.modified(note.file))
        }
        return summaries.sorted { lhs, rhs in
            switch scheme {
            case .timestamped:
                lhs.id > rhs.id
            case .repoNotes:
                lhs.id.localizedStandardCompare(rhs.id) == .orderedAscending
            }
        }
    }

    public func stamps() throws -> [String: Date] {
        var stamps: [String: Date] = [:]
        for note in try noteFiles() {
            stamps[note.id] = Self.modified(note.file)
        }
        return stamps
    }

    public func create(text: String = "", excluding excluded: String? = nil) throws -> String {
        try prepareRoot()
        let id = scheme.newID(now: now()) {
            $0 == excluded || FileManager.default.fileExists(atPath: fileURL(for: $0).path)
        }
        let url = fileURL(for: id)
        try Data().write(to: url, options: .withoutOverwriting)
        do {
            try Data((NoteRules.isBlank(text) ? "" : text).utf8).write(to: url, options: .atomic)
        } catch {
            try? FileManager.default.removeItem(at: url)
            throw error
        }
        return id
    }

    public func read(_ id: String) throws -> String {
        try String(contentsOf: noteURL(for: id), encoding: .utf8)
    }

    public func write(_ id: String, text: String) throws {
        try Data(text.utf8).write(to: noteURL(for: id), options: .atomic)
    }

    @discardableResult
    public func delete(_ id: String) throws -> URL? {
        let url = try noteURL(for: id)
        var trashed: NSURL?
        try FileManager.default.trashItem(at: url, resultingItemURL: &trashed)
        return trashed as URL?
    }

    @discardableResult
    public func discardIfBlank(_ id: String) throws -> Bool {
        let url = try noteURL(for: id)
        guard NoteRules.isBlank(try String(contentsOf: url, encoding: .utf8)) else { return false }
        try FileManager.default.removeItem(at: url)
        return true
    }

    func ensureRoot() throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    func prepareRoot() throws {
        if scheme.createsRoot {
            try ensureRoot()
        } else if !FileManager.default.fileExists(atPath: root.path) {
            throw NotesError.missingRoot(root.path)
        }
    }

    public func fileURL(for id: String) -> URL {
        root.appendingPathComponent("\(id).\(NoteRules.noteExtension)")
    }

    func noteURL(for id: String) throws -> URL {
        guard scheme.accepts(id) else { throw NotesError.invalidNoteID(id) }
        guard let url = existingFile(at: fileURL(for: id)) else { throw NotesError.unknownNote(id) }
        return url
    }

    func existingFile(at candidate: URL) -> URL? {
        guard isInsideRoot(candidate) else { return nil }
        var isDirectory: ObjCBool = false
        let resolved = candidate.standardizedFileURL.resolvingSymlinksInPath()
        guard FileManager.default.fileExists(atPath: resolved.path, isDirectory: &isDirectory),
              !isDirectory.boolValue else { return nil }
        return candidate.standardizedFileURL
    }

    func isInsideRoot(_ url: URL) -> Bool {
        let rootPath = root.resolvingSymlinksInPath().standardizedFileURL.path
        let path = url.standardizedFileURL.resolvingSymlinksInPath().path
        return path.hasPrefix(rootPath + "/")
    }

    private func noteFiles() throws -> [(id: String, file: URL)] {
        guard FileManager.default.fileExists(atPath: root.path) else { return [] }
        let entries = try FileManager.default.contentsOfDirectory(
            at: root, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]
        )
        return entries.compactMap { entry in
            guard entry.pathExtension == NoteRules.noteExtension else { return nil }
            let id = entry.deletingPathExtension().lastPathComponent
            guard scheme.accepts(id), let file = existingFile(at: entry) else { return nil }
            return (id: id, file: file)
        }
    }

    private static func modified(_ file: URL) -> Date {
        (try? file.resourceValues(forKeys: [.contentModificationDateKey]))?
            .contentModificationDate ?? .distantPast
    }
}
