import AgenticCore
import AppKit
import SwiftUI

/// The Daily document in the notes section's detail column: the editor for daily.md, with the conflict banner
/// above it when the file changed outside the app, or a quiet line when the file cannot be read. The sidebar's
/// Daily row is hidden when there is no agentic repo, so this column never shows that case. The watch runs only
/// while this column is shown and the app is active; the save-on-quit and save-on-resign hooks are app-level
/// (`AppLifecycle`).
struct DailyView: View {
    @Bindable var model: DailyModel
    /// The right-click "Add to Board…" and "Start Task…" of a selection; see `NoteEditorView`.
    let onSelectionAction: (AddTaskChoice, String, NSRange) -> Void
    @State private var isEditorFocused = false

    var body: some View {
        content
            .onAppear {
                model.resumeWatch()
            }
            .onDisappear {
                model.pauseWatch()
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                model.resumeWatch()
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)) { _ in
                model.pauseWatch()
            }
            .alert(Strings.errorTitle, isPresented: errorIsPresented) {
                Button(Strings.okButton) { model.errorMessage = nil }
            } message: {
                Text(model.errorMessage ?? "")
            }
    }

    @ViewBuilder
    private var content: some View {
        switch model.status {
        case .ready:
            NoteEditorView(
                text: Binding(get: { model.editorText }, set: { model.editorTextChanged($0) }),
                documentId: DailyLocation.fileName,
                isFocused: $isEditorFocused,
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
        case .noRepo:
            EmptyView()
        case .unreadable:
            QuietEmptyState(title: Strings.dailyUnreadable)
        }
    }

    private var errorIsPresented: Binding<Bool> {
        Binding(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } }
        )
    }
}
