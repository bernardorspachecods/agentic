import Foundation

/// How a `NotesFolder` names, titles and judges its notes. The default scheme is the app's own
/// notes folder; `.repoNotes` is a repository's root, where only `notes.md`, `notes2.md`, ... are notes.
public enum NoteScheme: Sendable {
    /// Any `.md` file; new notes are named `YYYY-MM-DD-HHmm`; the title is the first line with text.
    case timestamped
    /// Only `notes` and `notes<N>` (N of 2 or more); new notes take the first free name; the title is the name.
    case repoNotes

    /// True when `id` can name a note under this scheme.
    func accepts(_ id: String) -> Bool {
        switch self {
        case .timestamped: NoteRules.isValidID(id)
        case .repoNotes: NoteRules.isRepoNoteName(id)
        }
    }

    /// The title the list shows for the note `id` holding `text`.
    func title(id: String, text: String) -> String {
        switch self {
        case .timestamped: NoteRules.title(of: text)
        case .repoNotes: id
        }
    }

    /// The folder under the root that holds the note's images: `assets` for the default scheme, a hidden
    /// `.notes-assets` in a repository, where a visible `assets` could collide with the repo's own.
    var assetsFolderName: String {
        switch self {
        case .timestamped: "assets"
        case .repoNotes: ".notes-assets"
        }
    }

    /// True when creating a note may create the root folder. A repository's folder must already exist.
    var createsRoot: Bool {
        self == .timestamped
    }

    /// The id for a new note: the first one `isTaken` does not report as used.
    func newID(now: Date, isTaken: (String) -> Bool) -> String {
        switch self {
        case .timestamped:
            let stamp = Self.stamp(for: now)
            var id = stamp
            var suffix = 2
            while isTaken(id) {
                id = "\(stamp)-\(suffix)"
                suffix += 1
            }
            return id
        case .repoNotes:
            var id = "notes"
            var number = 2
            while isTaken(id) {
                id = "notes\(number)"
                number += 1
            }
            return id
        }
    }

    private static func stamp(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd-HHmm"
        return formatter.string(from: date)
    }
}
