import Foundation

public struct NoteSummary: Equatable, Identifiable, Sendable {
    public let id: String
    public let title: String
    public let modified: Date

    public init(id: String, title: String, modified: Date) {
        self.id = id
        self.title = title
        self.modified = modified
    }
}

public enum NotesError: Error, Equatable, Sendable {
    case invalidNoteID(String)
    case unknownNote(String)
    case unknownRepo(String)
    case missingRoot(String)
    case invalidImageExtension(String)
    case unsafeLocation(String)
}
