import AppKit
import SwiftUI

/// The View menu items that switch the main window's section, Option+Cmd+1 for Notes and Option+Cmd+2
/// for Board. Each selects the section and brings the window forward, reopening it when it was closed.
struct SectionCommands: Commands {
    let sections: SectionModel
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(after: .sidebar) {
            Button(AppSection.notes.title) {
                show(.notes)
            }
            .keyboardShortcut("1", modifiers: [.command, .option])

            Button(AppSection.board.title) {
                show(.board)
            }
            .keyboardShortcut("2", modifiers: [.command, .option])
        }
    }

    private func show(_ section: AppSection) {
        sections.select(section)
        openWindow(id: AgenticWindow.main)
        NSApplication.shared.activate()
    }
}
