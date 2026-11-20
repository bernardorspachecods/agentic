import AppKit
import SwiftUI

/// The View menu items that switch the main window's section, Cmd+1 for Notes and Cmd+2
/// for Board. Each selects the section and brings the window forward, reopening it when it was closed.
struct SectionCommands: Commands {
    let sections: SectionModel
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
        }
    }

    private func show(_ section: AppSection) {
        sections.select(section)
        openWindow(id: AgenticWindow.main)
        NSApplication.shared.activate()
    }
}
