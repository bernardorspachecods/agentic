import Foundation

/// A folder of plain-Markdown notes. Each note is one `.md` file directly inside `root`.
///
/// Containment rule: every id or path an operation receives is resolved (symbolic links
/// included) and must stay inside `root`; otherwise the operation throws or returns nil.
/// Deletion moves the note to the Trash, never removes it.
public struct NotesFolder: Sendable {
    /// `~/agentic-notes`. The app's folder choice starts here; nothing else hardcodes a path.
    public static var defaultURL: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("agentic-notes", isDirectory: true)
    }

    public let root: URL
    let now: @Sendable () -> Date

    /// - Parameter now: the clock used for new note and image names; tests pass a fixed one.
    public init(root: URL, now: @escaping @Sendable () -> Date = { Date() }) {
        self.root = root
        self.now = now
    }

    /// Notes in the root, newest modification first (ties ordered by id). Ignores non-`.md`
    /// files, hidden files, directories and any link that leads outside the root.
    public func list() throws -> [NoteSummary] {
        let summaries = try noteFiles().map { note in
            let text = (try? String(contentsOf: note.file, encoding: .utf8)) ?? ""
            return NoteSummary(id: note.id, title: NoteRules.title(of: text), modified: Self.modified(note.file))
        }
        return summaries.sorted { lhs, rhs in
            lhs.modified == rhs.modified ? lhs.id < rhs.id : lhs.modified > rhs.modified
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

    /// Creates an empty note named `YYYY-MM-DD-HHmm.md` (local time), or `-2`, `-3`, ... after
    /// a name already in use. Never overwrites. Returns the new id.
    public func create() throws -> String {
        try ensureRoot()
        let stamp = Self.stamp(for: now())
        var id = stamp
        var suffix = 2
        while FileManager.default.fileExists(atPath: fileURL(for: id).path) {
            id = "\(stamp)-\(suffix)"
            suffix += 1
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

    /// Removes the note permanently, and only when its text is blank (empty or whitespace only):
    /// the one exception to "deletion goes to the Trash", because a blank note holds nothing to keep.
    /// Returns false, leaving the note, when it has any other character. Throws for an invalid or
    /// unknown id, as the other operations do.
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

    /// The path of the note file for a valid id; does not check that it exists.
    func fileURL(for id: String) -> URL {
        root.appendingPathComponent("\(id).\(NoteRules.noteExtension)")
    }

    /// The URL of an existing note, or a typed error for an invalid or unknown id.
    func noteURL(for id: String) throws -> URL {
        guard NoteRules.isValidID(id) else { throw NotesError.invalidNoteID(id) }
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
            guard NoteRules.isValidID(id), let file = existingFile(at: entry) else { return nil }
            return (id: id, file: file)
        }
    }

    private static func modified(_ file: URL) -> Date {
        (try? file.resourceValues(forKeys: [.contentModificationDateKey]))?
            .contentModificationDate ?? .distantPast
    }

    private static func stamp(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd-HHmm"
        return formatter.string(from: date)
    }
}
