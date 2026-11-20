import Foundation

extension NotesFolder {
    /// Notes whose id or text contains every word of `query`, case- and diacritic-insensitively,
    /// in any order. A blank query returns `list()`.
    public func search(_ query: String) throws -> [NoteSummary] {
        let notes = try list()
        guard !NoteRules.isBlank(query) else { return notes }
        return try notes.filter { note in
            let text = try read(note.id)
            return NoteRules.matches(query, text: note.id + "\n" + text)
        }
    }
}
