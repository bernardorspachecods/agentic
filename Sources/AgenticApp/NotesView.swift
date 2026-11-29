import AgenticCore
import AppKit
import SwiftUI

/// The notes section's detail column: the editor for the selected note, or the Daily document while Daily is
/// selected (`DailyView`), with the section's folder watch and alerts. The sidebar is `NotesSidebar`, shown in
/// the window's shared split view. The notes watch runs only while this column is shown and the app is active;
/// the Daily watch runs only while `DailyView` is shown.
struct NotesView: View {
    @Bindable var model: NotesModel
    let daily: DailyModel
    /// The one board: a selection's "Add to Board…" and "Start Task…" open its "Add To-do" sheet.
    let board: BoardModel

    var body: some View {
        detail
        // The folder watch belongs to the section; the save-on-quit and save-on-resign hooks are
        // app-level (`AppLifecycle`), so they still run with no window open.
        .onAppear {
            model.resumeFolderWatch()
        }
        .onDisappear {
            model.pauseFolderWatch()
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
        .alert(Strings.errorTitle, isPresented: errorIsPresented) {
            Button(Strings.okButton) { model.errorMessage = nil }
        } message: {
            Text(model.errorMessage ?? "")
        }
        .sheet(isPresented: newNoteIsPresented) {
            NewNoteSheet(model: model)
        }
    }

    @ViewBuilder
    private var detail: some View {
        if model.showsDaily {
            DailyView(model: daily, onSelectionAction: addSelection)
        } else {
            NoteDetailView(model: model, onSelectionAction: addSelection)
        }
    }

    /// Adds the selected text as a to-do on the board, with `choice`, from the open note or Daily.
    private func addSelection(_ choice: AddTaskChoice, _ text: String) {
        model.addSelectionToBoard(board, text: text, choice: choice)
    }

    /// True while the "New Note" sheet is shown. Closing it by any other way cancels.
    private var newNoteIsPresented: Binding<Bool> {
        Binding(
            get: { model.isNewNotePresented },
            set: { if !$0 { model.cancelNewNote() } }
        )
    }

    /// True while a deletion waits for confirmation. Any way of closing the alert other than "Delete"
    /// cancels.
    private var deleteIsPresented: Binding<Bool> {
        Binding(
            get: { model.pendingDeletion != nil },
            set: { if !$0 { model.cancelDelete() } }
        )
    }

    private var errorIsPresented: Binding<Bool> {
        Binding(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } }
        )
    }
}
