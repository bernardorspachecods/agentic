import AgenticCore
import SwiftUI

enum FormatRequest {
    static let bold = Notification.Name("agentic.format.bold")
    static let heading = Notification.Name("agentic.format.heading")
    static let sidePanelBold = Notification.Name("agentic.sidePanel.format.bold")
    static let sidePanelHeading = Notification.Name("agentic.sidePanel.format.heading")
    static let levelKey = "level"
}

enum FindRequest {
    static let query = Notification.Name("agentic.find.query")
    static let clear = Notification.Name("agentic.find.clear")
}

struct NotesCommands: Commands {
    let model: NotesModel
    let board: BoardModel
    let sections: SectionModel
    let shortcuts: ShortcutSettingsModel

    private var notesShown: Bool {
        sections.selected == .notes
    }

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button(Strings.newNote) {
                model.newNoteInCurrentRepo(board)
            }
            .shortcut(.newNote, shortcuts)
            .disabled(!notesShown || model.availableRepos.isEmpty)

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
                        name: FormatRequest.heading, object: nil, userInfo: [FormatRequest.levelKey: index + 1]
                    )
                }
                .shortcut(ShortcutAction.headings[index], shortcuts)
                .disabled(!notesShown || !model.editorIsShown)
            }
        }
    }
}
