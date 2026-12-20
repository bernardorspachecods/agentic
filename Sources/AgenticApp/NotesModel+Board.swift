import AgenticCore
import Foundation

extension NotesModel {
    func addSelectionToBoard(_ board: BoardModel, selection picked: (text: String, range: NSRange)? = nil, choice: AddTaskChoice? = nil) {
        guard let origin = selectionOrigin() else { return }
        let read = picked.map { (text: $0.text, range: $0.range, isFieldEditor: false) } ?? NoteSelection.current()
        guard let draft = TaskDraft.fromSelection(
            read?.text ?? "", root: URL(fileURLWithPath: origin.path), repoID: origin.repoID, source: origin.source,
            choice: choice, removable: read.flatMap { removableSelection(origin.place, read: $0) }
        ) else {
            errorMessage = Strings.selectTextFirst
            return
        }
        Task {
            await board.reload()
            board.beginAddTask(draft)
        }
    }

    func removeStartedSelection(_ selection: TaskSelection) -> Bool {
        switch selection.place {
        case .note(let key): removeFromNote(key, selection)
        case .file(let url): daily.removeSelection(selection, in: url)
        }
    }

    private func removableSelection(_ place: TaskSelection.Place, read: (text: String, range: NSRange, isFieldEditor: Bool)) -> TaskSelection? {
        let editor = switch place {
        case .note: editorText
        case .file: daily.editorText
        }
        guard !read.isFieldEditor else { return nil }
        return TaskSelection(place: place, text: read.text, range: read.range, in: editor)
    }

    private func selectionOrigin() -> (repoID: String?, path: String, source: String, place: TaskSelection.Place)? {
        if showsDaily {
            guard let repo = DailyLocation.agenticRepo(in: library.repos) else { return nil }
            return (nil, repo.path, DailyLocation.source, .file(DailyLocation.fileURL(for: repo)))
        }
        guard let key = selection, let repo = library.repos.first(where: { $0.id == key.repoID }) else { return nil }
        return (key.repoID, repo.path, "notes:\(key.noteID).md", .note(key))
    }
}
