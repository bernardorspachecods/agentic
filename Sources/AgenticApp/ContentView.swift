import AppKit
import SwiftUI

/// Which list the sidebar shows. Switched with the segmented control at the top of the sidebar.
enum WindowMode: Hashable {
    case notes
    case repos
}

/// The window: a sidebar with a mode switch, the list for the chosen mode, and the detail for it.
struct ContentView: View {
    @Bindable var model: NotesModel
    @Bindable var reposModel: ReposModel
    @Binding var mode: WindowMode

    var body: some View {
        NavigationSplitView {
            sidebar
                .safeAreaInset(edge: .top) { modeSwitch }
        } detail: {
            detail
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
        .alert(Strings.errorTitle, isPresented: errorIsPresented) {
            Button(Strings.okButton) { dismissError() }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    @ViewBuilder
    private var sidebar: some View {
        switch mode {
        case .notes: NotesSidebar(model: model)
        case .repos: ReposSidebar(model: reposModel)
        }
    }

    @ViewBuilder
    private var detail: some View {
        switch mode {
        case .notes: NoteDetailView(model: model)
        case .repos: RepoDetailView(model: reposModel)
        }
    }

    private var modeSwitch: some View {
        Picker(selection: modeBinding) {
            Text(Strings.notesMode).tag(WindowMode.notes)
            Text(Strings.reposMode).tag(WindowMode.repos)
        } label: {
            Text(Strings.modeLabel)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .padding(DesignSystem.modeSwitchInset)
    }

    /// Leaving Notes first saves the pending note text. If that save fails the switch does not
    /// happen, so no text is left behind unsaved.
    private var modeBinding: Binding<WindowMode> {
        Binding(
            get: { mode },
            set: { newMode in
                guard newMode != mode, model.flushPendingSave() else { return }
                mode = newMode
            }
        )
    }

    /// The main window's alert shows the notes message or a repos message that belongs here; a
    /// launch started from the menu bar panel is shown inline in the panel instead.
    private var errorMessage: String? {
        model.errorMessage ?? reposModel.mainWindowErrorMessage
    }

    private var errorIsPresented: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { if !$0 { dismissError() } }
        )
    }

    private func dismissError() {
        model.errorMessage = nil
        reposModel.dismissMainWindowError()
    }
}
