import AgenticCore
import Foundation
import SwiftUI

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

    private static let widthRange = Int(BoardColumnWidths.widthRange.lowerBound)...Int(BoardColumnWidths.widthRange.upperBound)

    private static func clampWidth(_ value: Int) -> Int {
        Int(BoardColumnWidths.clamp(Double(value)).rounded())
    }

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
