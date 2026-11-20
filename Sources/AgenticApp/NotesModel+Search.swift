import AgenticCore
import Foundation

extension NotesModel {
    /// Tells the editor to highlight the search in the open note and scroll to its first match, or to
    /// clear the highlight when the search is blank. The editor's find only paints attributes, so the note's
    /// text and file are never changed. Called when the search changes and when a note's text is shown.
    func postEditorSearch() {
        let phrase = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if NoteRules.isBlank(phrase) {
            NotificationCenter.default.post(name: FindRequest.clear, object: nil)
        } else {
            NotificationCenter.default.post(name: FindRequest.query, object: nil, userInfo: ["query": phrase])
        }
    }
}
