import AppKit
import SwiftUI

/// The window: a sidebar with search and the note list, and the editor for the selected note.
struct ContentView: View {
    @Bindable var model: NotesModel

    var body: some View {
        NavigationSplitView {
            NotesSidebar(model: model)
        } detail: {
            NoteDetailView(model: model)
        }
        .frame(minWidth: DesignSystem.windowMinWidth, minHeight: DesignSystem.windowMinHeight)
        .onAppear { model.resumeFolderWatch() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.resumeFolderWatch()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)) { _ in
            model.flushPendingSave()
            model.pauseFolderWatch()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
            model.prepareToQuit()
        }
        .alert(Strings.errorTitle, isPresented: errorIsPresented) {
            Button(Strings.okButton) { model.errorMessage = nil }
        } message: {
            Text(model.errorMessage ?? "")
        }
    }

    private var errorIsPresented: Binding<Bool> {
        Binding(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } }
        )
    }
}
