import Foundation

/// A folder of plain-Markdown notes. Each note is one `.md` file directly inside `root`; the
/// `scheme` decides which names are notes, how new ones are named and titled, and what counts as blank.
///
/// Containment rule: every id or path an operation receives is resolved (symbolic links
/// included) and must stay inside `root`; otherwise the operation throws or returns nil.
/// Deletion moves the note to the Trash, never removes it.
public struct NotesFolder: Sendable {
    public let root: URL
    let scheme: NoteScheme
    let now: @Sendable () -> Date

    /// - Parameter now: the clock used for new note and image names; tests pass a fixed one.
    public init(root: URL, scheme: NoteScheme = .timestamped, now: @escaping @Sendable () -> Date = { Date() }) {
        self.root = root
        self.scheme = scheme
        self.now = now
    }

    /// Notes in the root, ordered by id. Repo note numbers sort naturally; timestamped ids sort newest first.
    /// Ignores non-`.md`
    /// files, hidden files, directories and any link that leads outside the root.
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

    /// Note id to modification date for every note `list()` shows. Reads no note content, so a
    /// caller can poll it cheaply to see whether anything in the folder changed. A missing root
    /// gives an empty dictionary.
    public func stamps() throws -> [String: Date] {
        var stamps: [String: Date] = [:]
        for note in try noteFiles() {
            stamps[note.id] = Self.modified(note.file)
        }
        return stamps
    }

    /// Creates a note named by the scheme (`YYYY-MM-DD-HHmm`, or the first free `notes`, `notes2`, ...)
    /// as an empty file. A name in use is never overwritten, and neither is `excluded`, an id the caller
    /// still holds for a note it has open, even when that note's file is gone. Returns the new id. Only
    /// the default scheme creates a missing root; for the others a missing root throws `missingRoot`.
    public func create(excluding excluded: String? = nil) throws -> String {
        try prepareRoot()
        let id = scheme.newID(now: now()) {
            $0 == excluded || FileManager.default.fileExists(atPath: fileURL(for: $0).path)
        }
        try Data().write(to: fileURL(for: id), options: .withoutOverwriting)
        return id
    }

    /// The note's text, UTF-8.
    public func read(_ id: String) throws -> String {
        try String(contentsOf: noteURL(for: id), encoding: .utf8)
    }

    /// Replaces the note's text atomically. An unknown id throws; nothing is created.
    public func write(_ id: String, text: String) throws {
        try Data(text.utf8).write(to: noteURL(for: id), options: .atomic)
    }

    /// Moves the note to the Trash and returns where the Trash now holds it.
    @discardableResult
    public func delete(_ id: String) throws -> URL? {
        let url = try noteURL(for: id)
        var trashed: NSURL?
        try FileManager.default.trashItem(at: url, resultingItemURL: &trashed)
        return trashed as URL?
    }

    /// Removes the note permanently, and only when its text is blank (empty or whitespace only): the one
    /// exception to "deletion goes to the Trash", because a blank note holds nothing to keep. Returns
    /// false, leaving the note, when it has any other character. Throws for an invalid or unknown id,
    /// as the other operations do.
    @discardableResult
    public func discardIfBlank(_ id: String) throws -> Bool {
        let url = try noteURL(for: id)
        guard NoteRules.isBlank(try String(contentsOf: url, encoding: .utf8)) else { return false }
        try FileManager.default.removeItem(at: url)
        return true
    }

    // MARK: - Containment (shared by every operation)

    /// Creates the root if it is missing.
    func ensureRoot() throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    /// Makes the root ready for writing: the default scheme creates a missing root; for the others
    /// a missing root throws `missingRoot` and nothing is created.
    func prepareRoot() throws {
        if scheme.createsRoot {
            try ensureRoot()
        } else if !FileManager.default.fileExists(atPath: root.path) {
            throw NotesError.missingRoot(root.path)
        }
    }

    /// The path of the note file for a valid id; does not check that it exists.
    func fileURL(for id: String) -> URL {
        root.appendingPathComponent("\(id).\(NoteRules.noteExtension)")
    }

    /// The URL of an existing note, or a typed error for an invalid or unknown id.
    func noteURL(for id: String) throws -> URL {
        guard scheme.accepts(id) else { throw NotesError.invalidNoteID(id) }
        guard let url = existingFile(at: fileURL(for: id)) else { throw NotesError.unknownNote(id) }
        return url
    }

    /// The candidate if it is an existing regular file whose resolved location is inside the root.
    func existingFile(at candidate: URL) -> URL? {
        guard isInsideRoot(candidate) else { return nil }
        var isDirectory: ObjCBool = false
        let resolved = candidate.standardizedFileURL.resolvingSymlinksInPath()
        guard FileManager.default.fileExists(atPath: resolved.path, isDirectory: &isDirectory),
              !isDirectory.boolValue else { return nil }
        return candidate.standardizedFileURL
    }

    /// True when the resolved location of `url` (symbolic links followed) is inside the root.
    func isInsideRoot(_ url: URL) -> Bool {
        let rootPath = root.resolvingSymlinksInPath().standardizedFileURL.path
        let path = url.standardizedFileURL.resolvingSymlinksInPath().path
        return path.hasPrefix(rootPath + "/")
    }

    // MARK: - Private

    /// The note files `list()` and `stamps()` both show: `.md`, a valid id, inside the root, not
    /// hidden. A missing root has none. Eligibility is decided here only.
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
