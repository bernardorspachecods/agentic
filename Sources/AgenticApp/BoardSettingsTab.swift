import AgenticCore
import Foundation
import SwiftUI

/// The Board tab of the Settings window: the reset widths of the board's side columns, the button that
/// puts the columns back to them, and the button that copies the widths on the board into them. The fields
/// hold whole points inside the limits of `BoardColumnWidths`. The board reads the stored values through
/// `@AppStorage`, so an open board shows a change at once.
struct BoardSettingsTab: View {
    @AppStorage(SettingsKeys.boardToDoWidth) private var draggedToDo: Double?
    @AppStorage(SettingsKeys.boardToMergeWidth) private var draggedToMerge: Double?
    @AppStorage(SettingsKeys.boardToDoResetWidth) private var toDoReset = Int(BoardColumnWidths.defaultWidth)
    @AppStorage(SettingsKeys.boardToMergeResetWidth) private var toMergeReset = Int(BoardColumnWidths.defaultWidth)

    var body: some View {
        Form {
            Section {
                TerminalDimensionRow(
                    title: Strings.toDoWidthLabel,
                    value: $toDoReset,
                    range: Self.widthRange,
                    clamp: Self.clampWidth,
                    fallback: Int(BoardColumnWidths.defaultWidth)
                )
                TerminalDimensionRow(
                    title: Strings.toMergeWidthLabel,
                    value: $toMergeReset,
                    range: Self.widthRange,
                    clamp: Self.clampWidth,
                    fallback: Int(BoardColumnWidths.defaultWidth)
                )
            }
            Section {
                Button(Strings.resetColumnWidths) {
                    UserDefaults.standard.removeObject(forKey: SettingsKeys.boardToDoWidth)
                    UserDefaults.standard.removeObject(forKey: SettingsKeys.boardToMergeWidth)
                }
                Button(Strings.useCurrentWidths, action: useCurrentWidths)
            } footer: {
                Text(Strings.resetColumnWidthsCaption)
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .fixedSize(horizontal: false, vertical: true)
        .navigationTitle(SettingsTab.board.title)
    }

    /// The limits of a reset width, in whole points: the same range the board clamps to.
    private static let widthRange = Int(BoardColumnWidths.widthRange.lowerBound)...Int(BoardColumnWidths.widthRange.upperBound)

    private static func clampWidth(_ value: Int) -> Int {
        Int(BoardColumnWidths.clamp(Double(value)).rounded())
    }

    /// Copies the widths the board shows now (the dragged ones, or the reset ones where none is dragged)
    /// into the two fields. The dragged widths stay as they are.
    private func useCurrentWidths() {
        let current = BoardColumnWidths.resolved(
            toDo: draggedToDo,
            toMerge: draggedToMerge,
            resetToDo: Double(toDoReset),
            resetToMerge: Double(toMergeReset)
        )
        toDoReset = Self.clampWidth(Int(current.toDo.rounded()))
        toMergeReset = Self.clampWidth(Int(current.toMerge.rounded()))
    }
}
