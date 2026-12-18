import AgenticCore
import SwiftUI

struct TerminalSettingsTab: View {
    @AppStorage(SettingsKeys.terminalColumns) private var columns = TerminalSize.default.columns
    @AppStorage(SettingsKeys.terminalRows) private var rows = TerminalSize.default.rows
    @AppStorage(SettingsKeys.gridColumns) private var gridColumns = WindowGrid.default.columns
    @AppStorage(SettingsKeys.gridRows) private var gridRows = WindowGrid.default.rows
    @AppStorage(SettingsKeys.gridHorizontalOverlap) private var gridHorizontalOverlap = WindowGrid.default.horizontalOverlap
    @AppStorage(SettingsKeys.gridVerticalOverlap) private var gridVerticalOverlap = WindowGrid.default.verticalOverlap
    @AppStorage(SettingsKeys.gridGroupByRepo) private var gridGroupByRepo = WindowGrid.default.groupByRepo
    @AppStorage(SettingsKeys.gridAlwaysForNewWindows) private var gridAlwaysForNewWindows = false

    @AppStorage(SettingsKeys.gridArrangeOnClose) private var gridArrangeOnClose = false
    @AppStorage(SettingsKeys.gridArrangeOnMove) private var gridArrangeOnMove = false
    @AppStorage(SettingsKeys.gridSwapOnDrag) private var gridSwapOnDrag = TerminalSettings.swapOnDragDefault

    var body: some View {
        Form {
            Section {
                TerminalDimensionRow(
                    title: Strings.columnsLabel,
                    value: $columns,
                    range: TerminalSize.columnRange,
                    clamp: TerminalSize.clampColumns
                )
                TerminalDimensionRow(
                    title: Strings.rowsLabel,
                    value: $rows,
                    range: TerminalSize.rowRange,
                    clamp: TerminalSize.clampRows
                )
            } header: {
                Text(Strings.sizeSection)
            } footer: {
                Text("\(Strings.settingsCaption) \(Strings.iTermSizeNote)")
            }
            Section {
                TerminalDimensionRow(
                    title: Strings.gridColumnsLabel,
                    value: $gridColumns,
                    range: WindowGrid.columnRange,
                    clamp: WindowGrid.clampColumns
                )
                TerminalDimensionRow(
                    title: Strings.gridRowsLabel,
                    value: $gridRows,
                    range: WindowGrid.rowRange,
                    clamp: WindowGrid.clampRows
                )
                TerminalDimensionRow(
                    title: Strings.gridHorizontalOverlapLabel,
                    value: $gridHorizontalOverlap,
                    range: WindowGrid.overlapRange,
                    clamp: WindowGrid.clampOverlap
                )
                TerminalDimensionRow(
                    title: Strings.gridVerticalOverlapLabel,
                    value: $gridVerticalOverlap,
                    range: WindowGrid.overlapRange,
                    clamp: WindowGrid.clampOverlap
                )
                Toggle(Strings.gridGroupByRepoLabel, isOn: $gridGroupByRepo)
                Toggle(Strings.gridSwapOnDragLabel, isOn: $gridSwapOnDrag)
                Toggle(Strings.gridAlwaysForNewWindowsLabel, isOn: $gridAlwaysForNewWindows)
                Toggle(Strings.gridArrangeOnCloseLabel, isOn: $gridArrangeOnClose)
                Toggle(Strings.gridArrangeOnMoveLabel, isOn: $gridArrangeOnMove)
            } header: {
                Text(Strings.gridSection)
            } footer: {
                Text(Strings.gridCaption)
            }
            Section {
                Button(Strings.restoreDefaults) {
                    columns = TerminalSize.default.columns
                    rows = TerminalSize.default.rows
                    gridColumns = WindowGrid.default.columns
                    gridRows = WindowGrid.default.rows
                    gridHorizontalOverlap = WindowGrid.default.horizontalOverlap
                    gridVerticalOverlap = WindowGrid.default.verticalOverlap
                    gridGroupByRepo = WindowGrid.default.groupByRepo
                    gridAlwaysForNewWindows = false
                    gridArrangeOnClose = false
                    gridArrangeOnMove = false
                    gridSwapOnDrag = TerminalSettings.swapOnDragDefault
                }
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .fixedSize(horizontal: false, vertical: true)
        .navigationTitle(SettingsTab.terminal.title)
    }
}

struct TerminalDimensionRow: View {
    let title: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    let clamp: (Int) -> Int
    var fallback: Int?
    @State private var text = ""

    var body: some View {
        LabeledContent(title) {
            HStack(spacing: DesignSystem.settingsFieldSpacing) {
                TextField(title, text: $text)
                    .labelsHidden()
                    .multilineTextAlignment(.trailing)
                    .frame(width: DesignSystem.settingsFieldWidth)
                    .onSubmit(commit)
                    .onChange(of: text, storeIfInRange)
                Stepper(title, value: $value, in: range)
                    .labelsHidden()
            }
        }
        .onAppear { text = String(clamp(value)) }
        .onChange(of: value) { _, newValue in
            text = String(newValue)
        }
    }

    private func storeIfInRange(_: String, _ newText: String) {
        guard let typed = Int(newText.trimmingCharacters(in: .whitespaces)), range.contains(typed),
              typed != value else { return }
        value = typed
    }

    private func commit() {
        if let typed = Int(text.trimmingCharacters(in: .whitespaces)) {
            value = clamp(typed)
        } else if let fallback {
            value = fallback
        }
        text = String(value)
    }
}
