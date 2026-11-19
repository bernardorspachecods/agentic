import Foundation

/// One note as the list shows it. Values are read from the file each time, never cached.
public struct NoteSummary: Equatable, Identifiable, Sendable {
    /// The file name without the `.md` extension.
    public let id: String
    public let title: String
    /// The file's modification date, as the file system reports it.
    public let modified: Date

    public init(id: String, title: String, modified: Date) {
        self.id = id
        self.title = title
        self.modified = modified
    }
}

/// Typed failures of `NotesFolder`. Each one names the id or path it refused.
public enum NotesError: Error, Equatable, Sendable {
    /// The id is empty, contains `/` or `..`, or is `.`: it cannot name a note.
    case invalidNoteID(String)
    /// No note with this id exists inside the root (or it is a link leading out of it).
    case unknownNote(String)
    /// No repository in the list has this id.
    case unknownRepo(String)
    /// The folder a note would be created in does not exist.
    case missingRoot(String)
    /// The extension for an image has no letters or digits left after cleaning.
    case invalidImageExtension(String)
    /// An internal folder (such as `assets/`) is a link that leads outside the root.
    case unsafeLocation(String)
}
