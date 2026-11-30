import AgenticCore
import SwiftUI

/// The notifications the Format menu posts. Defined once here; the editor's bus names them in
/// `NoteEditorView`.
enum FormatRequest {
    static let bold = Notification.Name("agentic.format.bold")
    /// `userInfo["level"]` holds the heading level as an Int.
    static let heading = Notification.Name("agentic.format.heading")
}

/// The notes search highlight, sent to the editor through its bus. `query` carries `userInfo["query"]`, the
/// trimmed search, and scrolls to the first match; `clear` removes the highlight. Neither changes the note's text.
enum FindRequest {
    static let query = Notification.Name("agentic.find.query")
    static let clear = Notification.Name("agentic.find.clear")
}

/// Menu commands for the notes. Each command calls the same intent as its section "+"
/// or context-menu counterpart. They are disabled while the board section is shown. The Format commands and
/// New To-do from Selection also act on the Daily document while it is shown; Delete Note does not.
struct NotesCommands: Commands {
    let model: NotesModel
    /// The one board: "New To-do from Selection" opens its "New To-do" sheet on the main window.
    let board: BoardModel
    let sections: SectionModel
    /// The owner's shortcuts: each command takes its key from here, so a change applies at once.
    let shortcuts: ShortcutSettingsModel

    /// True while the notes section is the one shown.
    private var notesShown: Bool {
        sections.selected == .notes
    }

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            // Never while the New To-do sheet is open: its Create is the one that makes a note then.
            Button(Strings.newNote) {
                model.newNoteInCurrentRepo(board)
            }
            .shortcut(.newNote, shortcuts)
            .disabled(!notesShown || model.availableRepos.isEmpty || board.isAddPresented)

            // No shortcut on purpose: in a text editor Cmd+Delete means "delete to line start",
            // and a menu key equivalent would win over the editor and trash the whole note.
            Button(Strings.deleteNote) {
                model.deleteSelected()
            }
            .disabled(!notesShown || model.showsDaily)

            Button(Strings.addSelectionToBoard) {
                model.addSelectionToBoard(board)
            }
            .shortcut(.addSelectionToBoard, shortcuts)
            .disabled(!notesShown || !model.editorIsShown)
        }

        CommandMenu(Strings.formatMenu) {
            Button(Strings.bold) {
                NotificationCenter.default.post(name: FormatRequest.bold, object: nil)
            }
            .shortcut(.bold, shortcuts)
            .disabled(!notesShown || !model.editorIsShown)

            ForEach(Array(Strings.headingItems.enumerated()), id: \.offset) { index, title in
                Button(title) {
                    NotificationCenter.default.post(
                        name: FormatRequest.heading, object: nil, userInfo: ["level": index + 1]
                    )
                }
                .shortcut(ShortcutAction.headings[index], shortcuts)
                .disabled(!notesShown || !model.editorIsShown)
            }
        }
    }
}
