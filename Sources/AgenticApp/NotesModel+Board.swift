import AgenticCore
import Foundation

extension NotesModel {
    /// Opens the "New To-do" sheet on `board`, prefilled from the selected text: its title (the first line with
    /// text), the selection as the description with its images made absolute, the repo and the source. The open
    /// note gives its repo and `notes:<id>.md`; Daily gives no repo, so the sheet picks one as usual, and `daily`
    /// (its images are still made absolute against the agentic repo). `selection` is the text and range from a
    /// context menu; nil reads the editor's selection (the File menu command). `choice` opens the sheet on
    /// To-do or Task, else on the owner's last choice. Blank text shows the "select text" alert instead. The draft
    /// keeps the selection only when the editor holds it at that range (`removableSelection`).
    func addSelectionToBoard(_ board: BoardModel, selection picked: (text: String, range: NSRange)? = nil, choice: AddTaskChoice? = nil) {
        guard let origin = selectionOrigin() else { return }
        let read = picked.map { (text: $0.text, range: $0.range, isFieldEditor: false) } ?? NoteSelection.current()
        guard let made = SelectionDraft.make(selection: read?.text ?? "", root: URL(fileURLWithPath: origin.path)) else {
            errorMessage = Strings.selectTextFirst
            return
        }
        let draft = TaskDraft(
            repoID: origin.repoID, title: made.title, body: made.body, source: origin.source, choice: choice,
            selection: read.flatMap { removableSelection(origin.place, read: $0) }
        )
        Task {
            await board.reload()
            board.beginAddTask(draft)
        }
    }

    /// Takes a started to-do's selected text out of its note or Daily, and returns whether it was removed. Nothing is
    /// removed unless the text is found safely (`SelectionRemoval`). The board calls this once the launch succeeded.
    func removeStartedSelection(_ selection: TaskSelection) -> Bool {
        switch selection.place {
        case .note(let key): removeFromNote(key, selection)
        case .daily(let url): daily.removeSelection(selection, in: url)
        }
    }

    /// The selection a started to-do may take out of `place`: only text from the editor (not a field editor's) that the
    /// editor holds at the range now. Nil otherwise, so the form works as before and removes nothing.
    private func removableSelection(_ place: TaskSelection.Place, read: (text: String, range: NSRange, isFieldEditor: Bool)) -> TaskSelection? {
        let editor = switch place {
        case .note: editorText
        case .daily: daily.editorText
        }
        guard !read.isFieldEditor, SelectionRemoval.holds(read.text, at: read.range, in: editor) else { return nil }
        return TaskSelection(place: place, text: read.text, range: read.range)
    }

    /// The repo, folder, source and place a selection's to-do gets: no repo while Daily is shown (the agentic repo is
    /// still the folder of its images), else the open note's repo. Nil when there is no such repo or no note, or
    /// Daily's agentic repo is missing.
    private func selectionOrigin() -> (repoID: String?, path: String, source: String, place: TaskSelection.Place)? {
        if showsDaily {
            guard let repo = DailyLocation.agenticRepo(in: library.repos) else { return nil }
            return (nil, repo.path, DailyLocation.source, .daily(DailyLocation.fileURL(for: repo)))
        }
        guard let key = selection, let repo = library.repos.first(where: { $0.id == key.repoID }) else { return nil }
        return (key.repoID, repo.path, "notes:\(key.noteID).md", .note(key))
    }
}
