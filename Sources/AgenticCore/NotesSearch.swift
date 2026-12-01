import Foundation

extension NotesFolder {
    public func search(_ query: String) throws -> [NoteSummary] {
        let notes = try list()
        guard !NoteRules.isBlank(query) else { return notes }
        return try notes.filter { note in
            let text = try read(note.id)
            return NoteRules.matches(query, text: note.id + "\n" + text)
        }
    }
}
