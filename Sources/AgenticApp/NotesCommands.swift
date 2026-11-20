import SwiftUI

/// The notifications the Formatar menu posts. Defined once here; the editor's bus names them in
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
/// or context-menu counterpart. They are disabled while the board section is shown.
struct NotesCommands: Commands {
    let model: NotesModel
    /// The one board: "Add Selection to Board" opens its "Add To-do" sheet on the main window.
    let board: BoardModel
    let sections: SectionModel

    /// True while the notes section is the one shown.
    private var notesShown: Bool {
        sections.selected == .notes
    }

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button(Strings.newNote) {
                model.newNoteInCurrentRepo()
            }
            .keyboardShortcut("n", modifiers: .command)
            .disabled(!notesShown || model.availableRepos.isEmpty)

            // No shortcut on purpose: in a text editor Cmd+Delete means "delete to line start",
            // and a menu key equivalent would win over the editor and trash the whole note.
            Button(Strings.deleteNote) {
                model.deleteSelected()
            }
            .disabled(!notesShown)

            Button(Strings.addSelectionToBoard) {
                model.addSelectionToBoard(board)
            }
            .keyboardShortcut("t", modifiers: [.command, .shift])
            .disabled(!notesShown || model.selection == nil)
        }

        CommandMenu(Strings.formatMenu) {
            Button(Strings.bold) {
                NotificationCenter.default.post(name: FormatRequest.bold, object: nil)
            }
            .keyboardShortcut("b", modifiers: .command)
            .disabled(!notesShown || model.selection == nil)

            ForEach(Array(Strings.headingItems.enumerated()), id: \.offset) { index, title in
                Button(title) {
                    NotificationCenter.default.post(
                        name: FormatRequest.heading, object: nil, userInfo: ["level": index + 1]
                    )
                }
                .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: .command)
                .disabled(!notesShown || model.selection == nil)
            }
        }
    }
}
