import AgenticCore
import SwiftUI

/// The Terminal tab of the Settings window: the size of the terminal windows Agentic opens, as
/// columns and rows, and where the new iTerm window appears. The stored values are always inside
/// the limits (see `TerminalDimensionRow`).
struct TerminalSettingsTab: View {
    @AppStorage(SettingsKeys.terminalColumns) private var columns = TerminalSize.default.columns
    @AppStorage(SettingsKeys.terminalRows) private var rows = TerminalSize.default.rows
    @AppStorage(SettingsKeys.terminalPosition) private var position = WindowPlacement.system.storageValue
    @AppStorage(SettingsKeys.terminalPositionX) private var positionX = WindowPlacement.customDefault
    @AppStorage(SettingsKeys.terminalPositionY) private var positionY = WindowPlacement.customDefault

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
                Button(Strings.restoreDefaults) {
                    columns = TerminalSize.default.columns
                    rows = TerminalSize.default.rows
                    position = WindowPlacement.system.storageValue
                    positionX = WindowPlacement.customDefault
                    positionY = WindowPlacement.customDefault
                }
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .fixedSize(horizontal: false, vertical: true)
        .navigationTitle(SettingsTab.terminal.title)
    }
}

/// One dimension: a text field and a stepper for the same stored value. Typing is kept as text
/// until it is a number inside the limits, so an intermediate entry such as "1" for "140" is never
/// stored. Submitting clamps the text to the nearest limit, and nothing invalid is ever stored. Text
/// that is not a number (empty included) gives `fallback` when one is set, else keeps the stored value.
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

    /// Stores the typed number only when it is inside the limits.
    private func storeIfInRange(_: String, _ newText: String) {
        guard let typed = Int(newText.trimmingCharacters(in: .whitespaces)), range.contains(typed),
              typed != value else { return }
        value = typed
    }

    /// On submit: a number is clamped to the limits; anything else gives the fallback, or reverts to the
    /// stored value when there is none.
    private func commit() {
        if let typed = Int(text.trimmingCharacters(in: .whitespaces)) {
            value = clamp(typed)
        } else if let fallback {
            value = fallback
        }
        text = String(value)
    }
}
