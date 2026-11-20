import AgenticCore

extension NotesModel {
    /// The repo the "New Note" sheet starts with: the open note's repo while it is available, else the
    /// first available repo, else nil.
    var defaultRepoIDForNewNote: String? {
        if let selection, availableRepos.contains(where: { $0.id == selection.repoID }) {
            return selection.repoID
        }
        return availableRepos.first?.id
    }

    /// Opens the "New Note" sheet.
    func beginNewNote() {
        isNewNotePresented = true
    }

    /// Closes the "New Note" sheet without creating anything.
    func cancelNewNote() {
        isNewNotePresented = false
    }

    /// The sheet's "Create": closes the sheet, then creates and selects the note in the repo.
    func createNote(in repoID: String) {
        isNewNotePresented = false
        newNote(in: repoID)
    }
}
