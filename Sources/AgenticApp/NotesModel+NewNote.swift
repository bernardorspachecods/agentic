import AgenticCore

extension NotesModel {
    var newNoteDraft: TaskDraft {
        TaskDraft(
            repoID: showsDaily ? nil : selection?.repoID, title: "", body: "", source: TaskDraft.manualSource,
            choice: .note
        )
    }

    func newNoteInCurrentRepo(_ board: BoardModel) {
        guard let repoID = newNoteRepoID else {
            board.beginAddTask(newNoteDraft)
            return
        }
        newNote(in: repoID)
    }

    func createNoteFromBoard(in repoID: String, text: String) -> String? {
        checkFolder()
        errorMessage = nil
        daily.errorMessage = nil
        let wasDaily = dailySelected
        var made: NoteKey?
        if leaveDaily(), leaveOpenNote() {
            made = try? createNoteFile(in: repoID, text: NoteRules.isBlank(text) ? "" : text)
        }
        let failure = errorMessage ?? daily.errorMessage
        errorMessage = nil
        daily.errorMessage = nil
        guard let made else {
            dailySelected = wasDaily
            return failure ?? Strings.createFailed
        }
        selectCreated(made)
        return nil
    }

    func createNoteFromPanel(in repoID: String, text: String) -> String? {
        let current = RepoNotesLibrary(repos: reposProvider())
        let open = loadedKey.flatMap { $0.repoID == repoID ? $0.noteID : nil }
        do {
            _ = try createNoteFile(in: repoID, text: text, library: current, excluding: open)
        } catch {
            return Strings.createFailed
        }
        refresh(current)
        return nil
    }

    func createNoteFile(
        in repoID: String, text: String, library source: RepoNotesLibrary? = nil, excluding excluded: String? = nil
    ) throws -> NoteKey {
        let folder = try (source ?? library).folder(for: repoID)
        let key = NoteKey(repoID: repoID, noteID: try folder.create(excluding: excluded))
        do {
            try folder.write(key.noteID, text: text)
        } catch {
            _ = try? folder.discardIfBlank(key.noteID)
            throw error
        }
        return key
    }
}
