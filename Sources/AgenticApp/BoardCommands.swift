import SwiftUI

/// The Window menu item that opens the board, Cmd+Shift+B. The menu bar panel's "Open Board" row
/// opens the same window.
struct BoardCommands: Commands {
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(before: .windowList) {
            Button(Strings.boardMenuItem) {
                openWindow(id: AgenticWindow.board)
            }
            .keyboardShortcut("b", modifiers: [.command, .shift])
        }
    }
}
