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
    /// The Daily document, daily.md in the agentic repo: shown in the Notes section's detail column.
    @State private var daily: DailyModel
    /// The repos collapsed in the sidebar, shared by the Notes and Board sidebars.
    @State private var expansion: RepoExpansion
    /// The owner's shortcuts, read by the menu commands and changed in the Settings window.
    @State private var shortcuts: ShortcutSettingsModel
    /// Keep Awake: the mode, the scope and the power assertion, for Settings.
    @State private var keepAwake: KeepAwakeModel
    /// Voice notes: one capture from start to save, typed or dictated. Its shortcut is below.
    @State private var voiceNote: VoiceNoteModel
    /// The global shortcut of voice notes. Held here so it stays registered for the app's life; nil in the agent test copy.
    private let voiceHotKey: GlobalHotKey?
    private let lifecycle: AppLifecycle
    /// Presents launch errors from the menu bar panel as alerts; lives as long as the app.
    private let panelLaunchAlert: PanelLaunchAlert
    /// The New To-do panel, created once with the app; it shows the one board's New To-do form.
    private let newTaskPanel: NewTaskPanelController
    /// Shows the voice note panel while a capture is open; lives as long as the app.
    private let voicePresenter: VoiceNotePresenter

    init() {
        #if DEBUG
        // `--render-voice-note <out-dir>` draws the voice note panel's states into PNG files and exits here,
        // before any model, hotkey, poll or window starts.
        if VoiceNoteRender.isRequested { exit(VoiceNoteRender.run()) }
        #endif
        let repos = ReposModel()
        let dailyModel = DailyModel(repos: { repos.repos })
        let notes = NotesModel(repos: { repos.repos }, daily: dailyModel)
        let usageModel = UsageModel()
        _model = State(initialValue: notes)
        _reposModel = State(initialValue: repos)
        _usage = State(initialValue: usageModel)
        let boardModel = BoardModel(repos: { repos.repos })
        let sectionModel = SectionModel()
        boardModel.noteLinks = BoardNoteLinks(
            removeSelectedText: { [notes] in notes.removeStartedSelection($0) },
            createNote: { [notes, sectionModel] repoID, text in
                let failure = notes.createNoteFromBoard(in: repoID, text: text)
                if failure == nil { sectionModel.select(.notes) }
                return failure
            },
            createNoteFromPanel: { [notes] repoID, text in notes.createNoteFromPanel(in: repoID, text: text) }
        )
        boardModel.openSessionInFolder = { [repos] launch, folder in repos.openSession(launch, folder: folder) }
        _board = State(initialValue: boardModel)
        let taskPanel = NewTaskPanelController(board: boardModel)
        // The board shows the panel, or brings it forward, through this closure; the board decides when.
        boardModel.showNewTaskPanel = { [weak taskPanel] in taskPanel?.present() }
        newTaskPanel = taskPanel
        _sections = State(initialValue: sectionModel)
        _daily = State(initialValue: dailyModel)
        _expansion = State(initialValue: RepoExpansion())
        _shortcuts = State(initialValue: ShortcutSettingsModel())
        let keepAwakeModel = KeepAwakeModel()
        _keepAwake = State(initialValue: keepAwakeModel)
        let voice = VoiceNoteModel(repos: repos, notes: notes, daily: dailyModel, recorder: SpeechRecorder(), filer: .app)
        _voiceNote = State(initialValue: voice)
        voiceHotKey = Self.registerVoiceHotKey(voice)
        lifecycle = AppLifecycle(notes: notes, daily: dailyModel, voice: voice)
        panelLaunchAlert = PanelLaunchAlert(repos: repos)
        voicePresenter = VoiceNotePresenter(model: voice)
        // Polling starts with the app and runs while it runs, with or without a window.
        usageModel.start()
        keepAwakeModel.start()
        Foreground.armAtLaunch()
        AgentTestLaunch.openNewTaskPanelIfRequested(newTaskPanel)
        AgentTestLaunch.pasteIntoPanelOnRequest()
    }

    /// Registers the voice note shortcut. A shortcut that cannot be registered is not fatal: the model says
    /// so, and the rest of the app still works. The agent test copy registers none: the shortcut is the owner's, and a
    /// key press would open the test copy's panel as well.
    @MainActor
    private static func registerVoiceHotKey(_ voice: VoiceNoteModel) -> GlobalHotKey? {
        guard BuildChannel.current.takesForeground else { return nil }
        let hotKey = GlobalHotKey(binding: .voiceNote) { voice.openNote() }
        do {
            try hotKey.register()
        } catch {
            voice.hotKeyUnavailable = true
        }
        return hotKey
    }

    var body: some Scene {
        Window(AgenticInfo.appName, id: AgenticWindow.main) {
            ContentView(model: model, board: board, sections: sections, daily: daily,
                        expansion: expansion, keepAwake: keepAwake, repos: reposModel)
        }
        .commands {
            NotesCommands(model: model, board: board, sections: sections, shortcuts: shortcuts)
            SectionCommands(sections: sections, notes: model, board: board, expansion: expansion, shortcuts: shortcuts)
            BoardCommands(sections: sections, shortcuts: shortcuts)
        }

        MenuBarExtra {
            MenuBarPanel(
                usage: usage, repos: reposModel, sections: sections, board: board, newTask: newTaskPanel,
                voiceNote: voiceNote
            )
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
