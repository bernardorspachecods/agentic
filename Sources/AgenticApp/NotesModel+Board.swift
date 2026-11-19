import AgenticCore

extension NotesModel {
    /// Opens the "Add To-do" sheet on `board`, prefilled from the selected text: the open note's repo,
    /// the first line with text as the title, the whole selection as the description, and the note as
    /// the source. Blank or no selection shows the "select text" alert instead.
    func addSelectionToBoard(_ board: BoardModel) {
        guard let key = selection else { return }
        let text = NoteSelection.selectedText() ?? ""
        guard let title = TaskTitle.fromSelection(text) else {
            errorMessage = Strings.selectTextFirst
            return
        }
        let draft = TaskDraft(repoID: key.repoID, title: title, body: text, source: "notes:\(key.noteID).md")
        Task {
            await board.reload()
            board.beginAddTask(draft)
        }
    }
}
