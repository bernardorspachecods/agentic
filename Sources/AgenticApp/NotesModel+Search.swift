import AgenticCore
import Foundation

extension NotesModel {
    func postEditorSearch() {
        let phrase = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if NoteRules.isBlank(phrase) {
            NotificationCenter.default.post(name: FindRequest.clear, object: nil)
        } else {
            NotificationCenter.default.post(name: FindRequest.query, object: nil, userInfo: ["query": phrase])
        }
    }
}
