import AgenticCore
import SwiftUI

/// Scene identifiers. `openWindow` reopens the main window by its id after it was closed, or brings
/// the one that is open to the front: the main window is a single `Window`, never a `WindowGroup`,
/// so there is only ever one.
enum AgenticWindow {
    static let main = "main"
    static let board = "board"
}

@main
struct AgenticMain: App {
    @NSApplicationDelegateAdaptor(AgenticAppDelegate.self) private var appDelegate
    // One set of models for both scenes: created here, passed to the main window and the panel.
    @State private var model: NotesModel
    @State private var reposModel: ReposModel
    @State private var usage: UsageModel
    @State private var board: BoardModel
    /// The notes window's own board: its "Add To-do" sheet opens here, so the board window's sheet is not shown with it.
    @State private var noteBoard: BoardModel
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
        _noteBoard = State(initialValue: BoardModel(repos: { repos.repos }))
        lifecycle = AppLifecycle(notes: notes)
        panelLaunchAlert = PanelLaunchAlert(repos: repos)
        // Polling starts with the app and runs while it runs, with or without a window.
        usageModel.start()
    }

    var body: some Scene {
        Window(AgenticInfo.appName, id: AgenticWindow.main) {
            ContentView(model: model, board: noteBoard)
        }
        .commands {
            NotesCommands(model: model, board: noteBoard)
            BoardCommands()
        }

        Window(Strings.boardTitle, id: AgenticWindow.board) {
            BoardView(model: board)
        }

        MenuBarExtra {
            MenuBarPanel(usage: usage, repos: reposModel)
        } label: {
            UsageMenuLabel(usage: usage)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environment(reposModel)
        }
    }
}
