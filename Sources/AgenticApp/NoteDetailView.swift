import AgenticCore
import SwiftUI

/// The detail column: the editor for the selected note, or an empty state.
struct NoteDetailView: View {
    @Bindable var model: NotesModel
    /// The right-click "Add to Board…" and "Start Task…" of a selection; see `NoteEditorView`.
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
                // Deferred one turn, so the editor has already been given the note's text.
                Task { @MainActor in model.postEditorSearch() }
            }
        } else {
            QuietEmptyState(title: Strings.noNoteSelected)
        }
    }
}
