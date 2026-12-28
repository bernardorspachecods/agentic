import AgenticCore
import AppKit
import SwiftUI

struct TextFileView: View {
    @Bindable var model: TextFileModel
    let documentId: String
    var focusRequest = 0
    var focusesOnAppear = true
    let onSelectionAction: (AddTaskChoice, String, NSRange) -> Void
    @State private var isFocused = false

    var body: some View {
        content
            .onAppear {
                model.startWatching()
            }
            .onDisappear {
                model.stopWatching()
            }
            .onChange(of: focusRequest, initial: true) { old, new in
                if new > 0, old != new || focusesOnAppear { takeFocus() }
            }
            .alert(Strings.errorTitle, isPresented: errorIsPresented) {
                Button(Strings.okButton) { model.errorMessage = nil }
            } message: {
                Text(model.errorMessage ?? "")
            }
    }

    // ext: MarkdownEngine acts only on a change of this binding and never resets it when focus leaves.
    private func takeFocus() {
        isFocused = false
        Task { @MainActor in isFocused = true }
    }

    @ViewBuilder
    private var content: some View {
        switch model.status {
        case .ready:
            NoteEditorView(
                text: Binding(get: { model.editorText }, set: { model.editorTextChanged($0) }),
                documentId: documentId,
                isFocused: $isFocused,
                imageFolder: model.imageFolder,
                onPasteImage: model.markdownForPastedImage,
                onSelectionAction: onSelectionAction
            )
            .safeAreaInset(edge: .top) {
                if model.conflict {
                    ConflictBanner(
                        onKeep: { model.keepEditorVersion() },
                        onUseDisk: { model.useDiskVersion() }
                    )
                }
            }
        case .noFile:
            EmptyView()
        case .missing:
            QuietEmptyState(title: Strings.fileNotFound)
        case .unreadable:
            QuietEmptyState(title: Strings.fileUnreadable)
        }
    }

    private var errorIsPresented: Binding<Bool> {
        Binding(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } }
        )
    }
}
