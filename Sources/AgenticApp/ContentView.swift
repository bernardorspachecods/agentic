import AppKit
import SwiftUI

/// The window: the notes sidebar with its list and search, and the editor for the selected note.
struct ContentView: View {
    @Bindable var model: NotesModel
    /// The board whose "Add To-do" sheet this window shows (its own instance, not the board window's).
    @Bindable var board: BoardModel

    var body: some View {
        NavigationSplitView {
            NotesSidebar(model: model)
        } detail: {
            NoteDetailView(model: model)
        }
        .frame(minWidth: DesignSystem.windowMinWidth, minHeight: DesignSystem.windowMinHeight)
        // The folder watch belongs to the window; the save-on-quit and save-on-resign hooks are
        // app-level (`AppLifecycle`), so they still run with no window open.
        .onAppear {
            model.resumeFolderWatch()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.resumeFolderWatch()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)) { _ in
            model.pauseFolderWatch()
        }
        .alert(Strings.deleteNoteTitle, isPresented: deleteIsPresented) {
            Button(Strings.deleteButton, role: .destructive) { model.confirmDelete() }
            Button(Strings.cancelButton, role: .cancel) { model.cancelDelete() }
        } message: {
            if let pending = model.pendingDeletion {
                Text(Strings.deleteNoteMessage(note: pending.note, repo: pending.repo))
            }
        }
        .sheet(isPresented: addIsPresented) {
            BoardAddSheet(model: board)
        }
        .alert(Strings.errorTitle, isPresented: errorIsPresented) {
            Button(Strings.okButton) { model.errorMessage = nil }
        } message: {
            Text(model.errorMessage ?? "")
        }
    }

    /// True while a deletion waits for confirmation. Any way of closing the alert other than "Delete"
    /// cancels.
    private var deleteIsPresented: Binding<Bool> {
        Binding(
            get: { model.pendingDeletion != nil },
            set: { if !$0 { model.cancelDelete() } }
        )
    }

    /// True while the "Add To-do" sheet opened from this window is shown. Closing it by any other way cancels.
    private var addIsPresented: Binding<Bool> {
        Binding(
            get: { board.isAddPresented },
            set: { if !$0 { board.cancelAddTask() } }
        )
    }

    private var errorIsPresented: Binding<Bool> {
        Binding(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } }
        )
    }
}
