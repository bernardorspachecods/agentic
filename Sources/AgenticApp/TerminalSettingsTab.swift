import AgenticCore
import SwiftUI

struct TerminalSettingsTab: View {
    @AppStorage(SettingsKeys.terminalColumns) private var columns = TerminalSize.default.columns
    @AppStorage(SettingsKeys.terminalRows) private var rows = TerminalSize.default.rows
    @AppStorage(SettingsKeys.terminalPosition) private var position = WindowPlacement.system.storageValue
    @AppStorage(SettingsKeys.terminalPositionX) private var positionX = WindowPlacement.customDefault
    @AppStorage(SettingsKeys.terminalPositionY) private var positionY = WindowPlacement.customDefault
    @AppStorage(SettingsKeys.gridColumns) private var gridColumns = WindowGrid.default.columns
    @AppStorage(SettingsKeys.gridRows) private var gridRows = WindowGrid.default.rows
    @AppStorage(SettingsKeys.gridHorizontalOverlap) private var gridHorizontalOverlap = WindowGrid.default.horizontalOverlap
    @AppStorage(SettingsKeys.gridVerticalOverlap) private var gridVerticalOverlap = WindowGrid.default.verticalOverlap
    @AppStorage(SettingsKeys.gridGroupByRepo) private var gridGroupByRepo = WindowGrid.default.groupByRepo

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
                Picker(Strings.positionLabel, selection: $position) {
                    Text(Strings.positionSystem).tag(WindowPlacement.system.storageValue)
                    Text(Strings.positionCenter).tag(WindowPlacement.anchor(.center).storageValue)
                    Text(Strings.positionTopLeft).tag(WindowPlacement.anchor(.topLeft).storageValue)
                    Text(Strings.positionTopRight).tag(WindowPlacement.anchor(.topRight).storageValue)
                    Text(Strings.positionBottomLeft).tag(WindowPlacement.anchor(.bottomLeft).storageValue)
                    Text(Strings.positionBottomRight).tag(WindowPlacement.anchor(.bottomRight).storageValue)
                    Text(Strings.positionCustom).tag(WindowPlacement.customName)
                }
                if position == WindowPlacement.customName {
                    TerminalDimensionRow(
                        title: Strings.positionXLabel,
                        value: $positionX,
                        range: WindowPlacement.customRange,
                        clamp: WindowPlacement.clampCustom
                    )
                    TerminalDimensionRow(
                        title: Strings.positionYLabel,
                        value: $positionY,
                        range: WindowPlacement.customRange,
                        clamp: WindowPlacement.clampCustom
                    )
                }
            } header: {
                Text(Strings.positionSection)
            } footer: {
                Text(Strings.positionCaption)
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
            } header: {
                Text(Strings.gridSection)
            } footer: {
                Text(Strings.gridCaption)
            }
            Section {
                Button(Strings.restoreDefaults) {
                    columns = TerminalSize.default.columns
                    rows = TerminalSize.default.rows
                    position = WindowPlacement.system.storageValue
                    positionX = WindowPlacement.customDefault
                    positionY = WindowPlacement.customDefault
                    gridColumns = WindowGrid.default.columns
                    gridRows = WindowGrid.default.rows
                    gridHorizontalOverlap = WindowGrid.default.horizontalOverlap
                    gridVerticalOverlap = WindowGrid.default.verticalOverlap
                    gridGroupByRepo = WindowGrid.default.groupByRepo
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
