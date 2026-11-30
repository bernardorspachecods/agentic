import AgenticCore
import SwiftUI

/// The "Start Task" sheet: the task being started, then the start options (`BoardStartForm`) and a last
/// "Additional text" section, which is added to the prompt the session gets and is not stored in the task.
/// The reason they cannot start is shown above the buttons, and a board message (a failed image paste) with its OK.
/// Start is disabled while the values are refused, a message waits for its OK, or a start runs. The model owns the rules
/// and the memory; the sheet only holds what the owner chose. The controls take keyboard focus, with the system's focus
/// ring, when Keyboard Navigation is on in macOS, once the sheet opens.
struct BoardStartSheet: View {
    @Bindable var model: BoardModel
    @State private var values = BoardStartMemory.values(visibility: UsageVisibility.stored())
    @State private var additionalText = ""

    var body: some View {
        BoardSheetLayout {
            VStack(alignment: .leading, spacing: DesignSystem.Space.xs) {
                Text(Strings.startTaskTitle)
                    .textRole(.captionSecondary)
                if let title = model.startTitle {
                    Text(title)
                        .textRole(.sheetTitle)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        } content: {
            BoardStartForm(model: model, values: $values)
            BoardSheetEditorSection(
                label: Strings.additionalTextField, text: $additionalText,
                height: DesignSystem.boardStartSheetEditorHeight,
                imagePaths: model.startImagePaths(additionalText: additionalText),
                onPasteImage: { model.pastedImageMarkdown($0, folder: model.startFolder) }
            )
        } footer: {
            // While the start runs the sheet is closing: its failure then shows as the window's alert.
            if !model.isStarting, let message = model.message {
                BoardSheetMessage(text: message) { model.dismissMessage() }
            }
            if let problem = model.startProblem(values) {
                Text(problem)
                    .textRole(.captionSecondary)
            }
            HStack {
                Spacer()
                Button(Strings.cancelButton, role: .cancel) {
                    model.cancelStart()
                }
                .keyboardShortcut(.cancelAction)
                .disabled(model.isStarting)
                Button(Strings.startButton) {
                    model.start(values, additionalText: additionalText)
                }
                .sheetPrimaryButton(isEnabled: !model.isStarting && model.message == nil && model.startProblem(values) == nil)
            }
        }
    }
}
