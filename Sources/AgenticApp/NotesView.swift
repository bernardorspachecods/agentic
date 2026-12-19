import AgenticCore
import AppKit
import SwiftUI

struct NotesView: View {
    @Bindable var model: NotesModel
    let daily: TextFileModel
    let board: BoardModel

    var body: some View {
        detail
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
    }

    @ViewBuilder
    private var detail: some View {
        if model.showsDaily {
            TextFileView(model: daily, documentId: DailyLocation.fileName, onSelectionAction: addSelection)
        } else {
            NoteDetailView(model: model, onSelectionAction: addSelection)
        }
    }

    private func addSelection(_ choice: AddTaskChoice, _ text: String, _ range: NSRange) {
        model.addSelectionToBoard(board, selection: (text: text, range: range), choice: choice)
    }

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
