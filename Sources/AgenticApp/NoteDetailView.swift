import AgenticCore
import SwiftUI

struct NoteDetailView: View {
    @Bindable var model: NotesModel
    let onSelectionAction: (AddTaskChoice, String, NSRange) -> Void

    var body: some View {
        if let key = model.selection {
            NoteEditorView(
                text: Binding(get: { model.editorText }, set: { model.editorTextChanged($0) }),
                documentId: key.documentID,
                isFocused: $model.editorFocused,
                imageFolder: model.imageFolder,
                onPasteImage: model.markdownForPastedImage,
                onSelectionAction: onSelectionAction
            )
            .safeAreaInset(edge: .top) {
                if model.conflictKey == key {
                    ConflictBanner(
                        onKeep: { model.keepEditorVersion() },
                        onUseDisk: { model.useDiskVersion() }
                    )
                }
            }
            .onChange(of: key) { _, _ in
                Task { @MainActor in model.postEditorSearch() }
            }
        } else {
            QuietEmptyState(title: Strings.noNoteSelected)
        }
    }
}
