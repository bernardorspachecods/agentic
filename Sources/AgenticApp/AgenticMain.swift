import AgenticCore
import SwiftUI

/// Scene identifiers. `openWindow` reopens the main window by its id after it was closed.
enum AgenticWindow {
    static let main = "main"
}

@main
struct AgenticMain: App {
    @NSApplicationDelegateAdaptor(AgenticAppDelegate.self) private var appDelegate
    // One set of models for both scenes: created here, passed to the main window and the panel.
    @State private var model: NotesModel
    @State private var reposModel: ReposModel
    @State private var usage: UsageModel
    @State private var mode: WindowMode = .notes
    private let lifecycle: AppLifecycle
    /// Presents launch errors from the menu bar panel as alerts; lives as long as the app.
    private let panelLaunchAlert: PanelLaunchAlert

    init() {
        let notes = NotesModel()
        let repos = ReposModel()
        let usageModel = UsageModel()
        _model = State(initialValue: notes)
        _reposModel = State(initialValue: repos)
        _usage = State(initialValue: usageModel)
        lifecycle = AppLifecycle(notes: notes)
        panelLaunchAlert = PanelLaunchAlert(repos: repos)
        // Polling starts with the app and runs while it runs, with or without a window.
        usageModel.start()
    }

    var body: some Scene {
        WindowGroup(AgenticInfo.appName, id: AgenticWindow.main) {
            ContentView(model: model, reposModel: reposModel, mode: $mode)
        }
        .commands {
            NotesCommands(model: model, isNotesMode: mode == .notes)
        }

        MenuBarExtra {
            MenuBarPanel(usage: usage, repos: reposModel)
        } label: {
            UsageMenuLabel(usage: usage)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
        }
    }
}
