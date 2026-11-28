import AgenticCore
import SwiftUI

/// Scene identifier. `openWindow` reopens the main window by its id after it was closed, or brings
/// the one that is open to the front: the main window is a single `Window`, never a `WindowGroup`,
/// so there is only ever one. It holds both sections, Notes and Board.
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
    @State private var board: BoardModel
    /// The section the main window shows, shared by the window, the commands and the menu bar panel.
    @State private var sections: SectionModel
    /// The repos collapsed in the sidebar, shared by the Notes and Board sidebars.
    @State private var expansion: RepoExpansion
    /// The owner's shortcuts, read by the menu commands and changed in the Settings window.
    @State private var shortcuts: ShortcutSettingsModel
    /// Keep Awake: the mode, the scope and the power assertion, for Settings.
    @State private var keepAwake: KeepAwakeModel
    private let lifecycle: AppLifecycle
    /// Presents launch errors from the menu bar panel as alerts; lives as long as the app.
    private let panelLaunchAlert: PanelLaunchAlert

    init() {
        let repos = ReposModel()
        let notes = NotesModel(repos: { repos.repos })
        let usageModel = UsageModel()
        _model = State(initialValue: notes)
        _reposModel = State(initialValue: repos)
        _usage = State(initialValue: usageModel)
        _board = State(initialValue: BoardModel(repos: { repos.repos }))
        _sections = State(initialValue: SectionModel())
        _expansion = State(initialValue: RepoExpansion())
        _shortcuts = State(initialValue: ShortcutSettingsModel())
        let keepAwakeModel = KeepAwakeModel()
        _keepAwake = State(initialValue: keepAwakeModel)
        lifecycle = AppLifecycle(notes: notes)
        panelLaunchAlert = PanelLaunchAlert(repos: repos)
        // Polling starts with the app and runs while it runs, with or without a window.
        usageModel.start()
        keepAwakeModel.start()
    }

    var body: some Scene {
        Window(AgenticInfo.appName, id: AgenticWindow.main) {
            ContentView(model: model, board: board, sections: sections, expansion: expansion, keepAwake: keepAwake)
        }
        .commands {
            NotesCommands(model: model, board: board, sections: sections, shortcuts: shortcuts)
            SectionCommands(sections: sections, shortcuts: shortcuts)
        }

        MenuBarExtra {
            MenuBarPanel(usage: usage, repos: reposModel, sections: sections)
        } label: {
            UsageMenuLabel(keepAwake: keepAwake)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environment(reposModel)
                .environment(shortcuts)
                .environment(keepAwake)
                .environment(usage)
        }
    }
}
