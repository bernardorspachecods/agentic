import SwiftUI

/// The notifications the Formatar menu posts. Defined once here; the editor's bus names them in
/// `NoteEditorView`.
enum FormatRequest {
    static let bold = Notification.Name("agentic.format.bold")
    /// `userInfo["level"]` holds the heading level as an Int.
    static let heading = Notification.Name("agentic.format.heading")
}

/// Menu commands for the notes window. Each command calls the same intent as its section "+"
/// or context-menu counterpart.
struct NotesCommands: Commands {
    let model: NotesModel
    /// The board the notes window's "Add To-do" sheet belongs to.
    let board: BoardModel

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button(Strings.newNote) {
                model.newNoteInCurrentRepo()
            }
            .keyboardShortcut("n", modifiers: .command)
            .disabled(model.newNoteRepoID == nil)

            // No shortcut on purpose: in a text editor Cmd+Delete means "delete to line start",
            // and a menu key equivalent would win over the editor and trash the whole note.
            Button(Strings.deleteNote) {
                model.deleteSelected()
            }

            Button(Strings.addSelectionToBoard) {
                model.addSelectionToBoard(board)
            }
            .keyboardShortcut("t", modifiers: [.command, .shift])
            .disabled(model.selection == nil)
        }

        CommandMenu(Strings.formatMenu) {
            Button(Strings.bold) {
                NotificationCenter.default.post(name: FormatRequest.bold, object: nil)
            }
            .keyboardShortcut("b", modifiers: .command)
            .disabled(model.selection == nil)

            ForEach(Array(Strings.headingItems.enumerated()), id: \.offset) { index, title in
                Button(title) {
                    NotificationCenter.default.post(
                        name: FormatRequest.heading, object: nil, userInfo: ["level": index + 1]
                    )
                }
                .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: .command)
                .disabled(model.selection == nil)
            }
        }
    }
}
