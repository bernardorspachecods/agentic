import AgenticCore
import SwiftUI

/// The card detail sheet: the full title, the repo's name with its folder, the facts of the item from Core,
/// and the complete body, which scrolls and can be selected. Close and Escape dismiss it.
struct BoardDetailSheet: View {
    let model: BoardModel
    let item: BoardItem
    @State private var isEditing = false
    @State private var isSaving = false
    @State private var title = ""
    @State private var bodyText = ""

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
            if isEditing {
                Text(Strings.editDetailTitle)
                    .textRole(.subtitle)
            } else {
                Text(item.title)
                    .textRole(.sheetTitle)
                    .textSelection(.enabled)
            }
            VStack(alignment: .leading, spacing: DesignSystem.Space.xs) {
                Text(model.detailRepoName(for: item))
                    .textRole(.body)
                Text(item.repoPath)
                    .textRole(.captionSecondary)
                    .textSelection(.enabled)
            }
            ForEach(BoardDetail.facts(for: item), id: \.label) { fact in
                HStack(alignment: .firstTextBaseline, spacing: DesignSystem.Space.sm) {
                    Text(fact.label)
                        .textRole(.captionSecondary)
                    Text(fact.value)
                        .textRole(.caption)
                        .textSelection(.enabled)
                }
            }
            if isEditing {
                TextField(Strings.titleField, text: $title)
                Text(Strings.descriptionField)
                    .textRole(.captionSecondary)
                TextEditor(text: $bodyText)
                    .textRole(.body)
                    .scrollContentBackground(.hidden)
                    .padding(DesignSystem.Space.sm)
                    .frame(height: DesignSystem.boardSheetEditorHeight)
                    .sheetFieldBox()
            } else {
                ScrollView {
                    Text(model.detailBody(for: item) ?? Strings.noDescription)
                        .textRole(.body)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: DesignSystem.detailBodyHeight)
            }
            // A failed save shows here with its OK; the edits stay, and Save waits for the OK.
            if let message = model.message {
                BoardSheetMessage(text: message) { model.dismissMessage() }
            }
            HStack {
                Spacer()
                if isEditing {
                    Button(Strings.cancelButton, role: .cancel) {
                        cancelEdit()
                    }
                    .keyboardShortcut(.cancelAction)
                    Button(Strings.saveButton) {
                        Task {
                            isSaving = true
                            let saved = await model.saveDetailEdit(item: item, title: title, body: bodyText)
                            isSaving = false
                            if saved { isEditing = false }
                        }
                    }
                    .keyboardShortcut(.return, modifiers: .command)
                    .disabled(isSaving || model.message != nil || title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                } else {
                    if case .backlog = item {
                        Button(Strings.editButton) { beginEdit() }
                    } else if model.canEditDetail(item) {
                        Button(Strings.editButton) {
                            beginEdit()
                        }
                    }
                    Button(Strings.closeButton) {
                        model.closeDetail()
                    }
                    .keyboardShortcut(.cancelAction)
                }
            }
        }
        .padding(DesignSystem.Space.lg)
        .frame(width: DesignSystem.detailSheetWidth)
        .focusEffectDisabled()
    }

    /// Cancel and Escape leave the edit: the typed text is dropped, and a failed save's message goes with it.
    private func cancelEdit() {
        title = item.title
        bodyText = item.body
        isEditing = false
        model.clearMessage()
    }

    private func beginEdit() {
        title = item.title
        bodyText = item.body
        isEditing = true
    }
}
