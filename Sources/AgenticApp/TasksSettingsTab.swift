import SwiftUI

struct TasksSettingsTab: View {
    @AppStorage(SettingsKeys.taskPrefill) private var prefill = ""

    var body: some View {
        Form {
            Section {
                TextEditor(text: $prefill)
                    .textRole(.body)
                    .scrollContentBackground(.hidden)
                    .frame(height: DesignSystem.boardSheetEditorHeight)
                    .accessibilityLabel(Strings.taskPrefillSection)
            } header: {
                Text(Strings.taskPrefillSection)
            } footer: {
                Text(Strings.taskPrefillCaption)
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .fixedSize(horizontal: false, vertical: true)
        .navigationTitle(SettingsTab.tasks.title)
    }
}
