import AgenticCore
import Foundation

extension NotesModel {
    /// Opens the "Add To-do" sheet on `board`, prefilled from the selected text: its title (the first line with
    /// text), the selection as the description with its images made absolute, the repo and the source. The open
    /// note gives its repo and `notes:<id>.md`; Daily gives the agentic repo and `daily`. `text` is the selection
    /// from a context menu; nil reads the editor's selection (the File menu command). `choice` opens the sheet on
    /// Add or Start, else on the owner's last choice. Blank text shows the "select text" alert instead.
    func addSelectionToBoard(_ board: BoardModel, text: String? = nil, choice: AddTaskChoice? = nil) {
        guard let origin = selectionOrigin() else { return }
        let selected = text ?? NoteSelection.selectedText() ?? ""
        guard let made = SelectionDraft.make(selection: selected, root: URL(fileURLWithPath: origin.path)) else {
            errorMessage = Strings.selectTextFirst
            return
        }
        let draft = TaskDraft(
            repoID: origin.repoID, title: made.title, body: made.body, source: origin.source, choice: choice
        )
        Task {
            await board.reload()
            board.beginAddTask(draft)
        }
    }

    /// The repo and source a selection's to-do gets: Daily's agentic repo while Daily is shown, else the open
    /// note's repo. Nil when there is no such repo or no note or Daily is shown.
    private func selectionOrigin() -> (repoID: String, path: String, source: String)? {
        if showsDaily {
            guard let repo = DailyLocation.agenticRepo(in: library.repos) else { return nil }
            return (repo.id, repo.path, DailyLocation.source)
        }
        guard let key = selection, let repo = library.repos.first(where: { $0.id == key.repoID }) else { return nil }
        return (key.repoID, repo.path, "notes:\(key.noteID).md")
    }
}
