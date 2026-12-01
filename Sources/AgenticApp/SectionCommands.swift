import AgenticCore
import AppKit
import SwiftUI

struct SectionCommands: Commands {
    let sections: SectionModel
    let notes: NotesModel
    let board: BoardModel
    let expansion: RepoExpansion
    let shortcuts: ShortcutSettingsModel
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(after: .sidebar) {
            Button(AppSection.notes.title) {
                show(.notes)
            }
            .shortcut(.showNotes, shortcuts)

            Button(AppSection.board.title) {
                show(.board)
            }
            .shortcut(.showBoard, shortcuts)

            Divider()

            Button(Strings.expandAllRepositories) {
                setAll(open: true)
            }
            .shortcut(.expandAllRepositories, shortcuts)
            .disabled(repoIDs(open: true).isEmpty)

            Button(Strings.collapseAllRepositories) {
                setAll(open: false)
            }
            .shortcut(.collapseAllRepositories, shortcuts)
            .disabled(repoIDs(open: false).isEmpty)
        }
    }

    private func show(_ section: AppSection) {
        sections.select(section)
        openWindow(id: AgenticWindow.main)
        Foreground.activateApp()
    }

    private var rows: [SidebarRow] {
        switch sections.selected {
        case .notes: notes.sidebarRows(collapsed: expansion.collapsed)
        case .board: board.sidebarRows(collapsed: expansion.collapsed)
        }
    }

    private func repoIDs(open: Bool) -> [String] {
        SidebarKeyRule.allRepoIDs(direction: open ? .open : .close, rows: rows)
    }

    private func setAll(open: Bool) {
        for repoID in repoIDs(open: open) {
            expansion.setExpanded(repoID, open)
        }
    }
}
