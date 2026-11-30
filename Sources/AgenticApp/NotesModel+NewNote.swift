import AgenticCore

/// Note creation. The toolbar "+" and Cmd+N of the notes section open the New To-do form on its Note choice
/// (`newNoteDraft`), and the form's Note makes its note through `createNoteFromBoard`, which the app wires to the board.
/// The file is made by `createNoteFile`, and the new note is shown by `selectCreated` in `NotesModel.swift`.
extension NotesModel {
    /// The draft the toolbar "+" and Cmd+N give the New To-do form on Note: the open note's repo (nil with no note open
    /// or with Daily shown), and empty texts.
    var newNoteDraft: TaskDraft {
        TaskDraft(
            repoID: showsDaily ? nil : selection?.repoID, title: "", body: "", source: TaskDraft.manualSource,
            choice: .note
        )
    }

    /// Cmd+N: creates a note in `newNoteRepoID` when that repo is clear; otherwise opens the form on Note.
    func newNoteInCurrentRepo(_ board: BoardModel) {
        guard let repoID = newNoteRepoID else {
            board.beginAddTask(newNoteDraft)
            return
        }
        newNote(in: repoID)
    }

    /// The Note choice's Create. The repos and their stamps are read first, as a poll does, since the form may be open
    /// over Board. It then leaves Daily and the open note as any move does, makes a note in `repoID` holding `text`
    /// (blank makes an empty note) and selects it. Returns nil once the note exists. Otherwise returns the message the
    /// form shows, with nothing left on disk, and Daily is shown again when it was left; the notes' own alerts are
    /// cleared, so the failure shows once.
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

    /// The panel's Note: makes the note in `repoID` holding `text` and shows it in the list. It leaves Daily, the open
    /// note, its pending save, a conflict and the selection as they are, and it does not show the Notes section. The
    /// repos are read fresh, so a repo just added is found; `library` is not replaced, since the open note's save uses it.
    /// The loaded note's id is never chosen, since its pending save writes to that file even when it is gone. Returns nil
    /// once the note exists; otherwise the message the panel shows, with nothing left on disk.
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

    /// Creates a note in the repo holding `text` and returns its key. A write that fails removes the note again, so a
    /// failure leaves nothing on disk. Throws the failure. `library` defaults to the model's; `excluded` is an id
    /// `NotesFolder.create` never chooses.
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
