import AgenticCore
import SwiftUI

enum AgenticWindow {
    static let main = "main"
}

@main
struct AgenticMain: App {
    @NSApplicationDelegateAdaptor(AgenticAppDelegate.self) private var appDelegate
    @State private var model: NotesModel
    @State private var reposModel: ReposModel
    @State private var usage: UsageModel
    @State private var board: BoardModel
    @State private var sections: SectionModel
    @State private var daily: DailyModel
    @State private var expansion: RepoExpansion
    @State private var shortcuts: ShortcutSettingsModel
    @State private var keepAwake: KeepAwakeModel
    @State private var voiceNote: VoiceNoteModel
    private let voiceHotKey: GlobalHotKey?
    private let lifecycle: AppLifecycle
    private let panelLaunchAlert: PanelLaunchAlert
    private let newTaskPanel: NewTaskPanelController
    private let voicePresenter: VoiceNotePresenter

    init() {
        #if DEBUG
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
        usageModel.start()
        keepAwakeModel.start()
        Foreground.armAtLaunch()
        AgentTestLaunch.openNewTaskPanelIfRequested(newTaskPanel)
        AgentTestLaunch.pasteIntoPanelOnRequest()
    }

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
