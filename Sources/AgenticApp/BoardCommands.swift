import AgenticCore
import SwiftUI

struct FocusedBoardKey: FocusedValueKey {
    typealias Value = BoardModel
}

extension FocusedValues {
    var boardModel: BoardModel? {
        get { self[FocusedBoardKey.self] }
        set { self[FocusedBoardKey.self] = newValue }
    }
}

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

    private func actionButton(_ action: BoardAction, _ shortcut: ShortcutAction) -> some View {
        Button(action.title) {
            board?.runOnSelection(action)
        }
        .shortcut(shortcut, shortcuts)
        .disabled(!isEnabled { $0.canRunOnSelection(action) })
    }

    private func isEnabled(_ check: (BoardModel) -> Bool) -> Bool {
        guard sections.selected == .board, let board else { return false }
        return check(board)
    }
}
