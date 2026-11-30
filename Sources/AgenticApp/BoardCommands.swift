import AgenticCore
import SwiftUI

/// The board the focused main window shows. `BoardView` publishes it as a focused scene value, so it is nil with the
/// main window closed or Settings in front, and `BoardCommands` reads it through `@FocusedValue`.
struct FocusedBoardKey: FocusedValueKey {
    typealias Value = BoardModel
}

extension FocusedValues {
    var boardModel: BoardModel? {
        get { self[FocusedBoardKey.self] }
        set { self[FocusedBoardKey.self] = newValue }
    }
}

/// The Card menu: every action of a board card, reachable by the keyboard. Each item acts on the board's selected
/// card through `BoardModel+Commands`, the same calls the card uses. An item is enabled only when the main window is
/// the focused scene and the Board section is shown; the selected card, when it is shown, decides the rest (no sheet
/// or alert is open, and the card offers the action). Open Details also needs a selected card that is shown. Each
/// item takes the shortcut the owner set in Settings, Shortcuts; none has a default.
struct BoardCommands: Commands {
    let sections: SectionModel
    let shortcuts: ShortcutSettingsModel
    @FocusedValue(\.boardModel) private var board: BoardModel?

    var body: some Commands {
        CommandMenu(Strings.cardMenu) {
            Button(Strings.openDetails) {
                board?.openSelectedDetail()
            }
            .shortcut(.cardOpenDetails, shortcuts)
            .disabled(!isEnabled { $0.hasSelectedCard })

            Divider()

            actionButton(.start, .cardStart)
            actionButton(.showWindow, .cardShowWindow)
            actionButton(.enterMerge, .cardEnterMerge)
            actionButton(.leaveMerge, .cardLeaveMerge)

            Divider()

            actionButton(.delete, .cardDelete)
        }
    }

    /// One card action, titled as the card titles it. Delete goes through the board's confirm alert, as on the card.
    private func actionButton(_ action: BoardAction, _ shortcut: ShortcutAction) -> some View {
        Button(action.title) {
            board?.runOnSelection(action)
        }
        .shortcut(shortcut, shortcuts)
        .disabled(!isEnabled { $0.canRunOnSelection(action) })
    }

    /// True when the Board section is shown, the window's board is focused, and `check` holds. The selected card
    /// is nil while a sheet or alert is open, so `check` never runs then.
    private func isEnabled(_ check: (BoardModel) -> Bool) -> Bool {
        guard sections.selected == .board, let board else { return false }
        return check(board)
    }
}
