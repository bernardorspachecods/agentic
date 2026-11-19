import Foundation

extension NotesFolder {
    /// Notes whose id or text contains every word of `query`, case- and diacritic-insensitively,
    /// in any order. A blank query returns `list()`.
    public func search(_ query: String) throws -> [NoteSummary] {
        let words = NoteRules.fold(query).split(whereSeparator: { $0.isWhitespace }).map(String.init)
        let notes = try list()
        guard !words.isEmpty else { return notes }
        return try notes.filter { note in
            let text = try read(note.id)
            let haystack = NoteRules.fold(note.id + "\n" + text)
            return words.allSatisfy { haystack.contains($0) }
        }
    }
}
