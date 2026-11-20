import SwiftUI

/// The detail column: the editor for the selected note, or an empty state.
struct NoteDetailView: View {
    @Bindable var model: NotesModel

    var body: some View {
        if let key = model.selection {
            NoteEditorView(
                model: model,
                text: Binding(get: { model.editorText }, set: { model.editorTextChanged($0) }),
                documentId: key.documentID,
                isFocused: $model.editorFocused
            )
            .safeAreaInset(edge: .top) {
                if model.conflictKey == key {
                    conflictBanner
                }
            }
            .onChange(of: key) { _, _ in
                // Deferred one turn, so the editor has already been given the note's text.
                Task { @MainActor in model.postEditorSearch() }
            }
        } else {
            ContentUnavailableView(Strings.chooseNote, systemImage: "doc.text")
        }
    }

    private var conflictBanner: some View {
        HStack {
            Text(Strings.conflictBanner)
            Spacer()
            Button(Strings.keepMyVersion) { model.keepEditorVersion() }
            Button(Strings.useDiskVersion) { model.useDiskVersion() }
        }
        .padding(.horizontal, DesignSystem.Space.md)
        .padding(.vertical, DesignSystem.Space.sm)
        .barBackground()
    }
}
