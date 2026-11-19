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
    let usage: UsageModel

    var body: some View {
        NavigationSplitView {
            sidebar
                .safeAreaInset(edge: .top) { modeSwitch }
                .safeAreaInset(edge: .bottom) { UsageFooter(model: usage) }
        } detail: {
            detail
        }
        .frame(minWidth: DesignSystem.windowMinWidth, minHeight: DesignSystem.windowMinHeight)
        .onAppear {
            model.resumeFolderWatch()
            usage.start()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.resumeFolderWatch()
            usage.start()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)) { _ in
            model.flushPendingSave()
            model.pauseFolderWatch()
            usage.pause()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
            model.prepareToQuit()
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

    /// Leaving Notas first saves the pending note text. If that save fails the switch does not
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

    private var errorMessage: String? {
        model.errorMessage ?? reposModel.errorMessage
    }

    private var errorIsPresented: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { if !$0 { dismissError() } }
        )
    }

    private func dismissError() {
        model.errorMessage = nil
        reposModel.errorMessage = nil
    }
}
