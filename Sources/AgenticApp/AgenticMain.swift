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
    /// Voice notes: one capture from start to save, spoken or typed. Its shortcuts are below.
    @State private var voiceNote: VoiceNoteModel
    /// The two global shortcuts of voice notes. Held here so they stay registered for the app's life.
    private let voiceHotKeys: [GlobalHotKey]
    private let lifecycle: AppLifecycle
    /// Presents launch errors from the menu bar panel as alerts; lives as long as the app.
    private let panelLaunchAlert: PanelLaunchAlert
    /// Shows the voice note panel while a capture is open; lives as long as the app.
    private let voicePresenter: VoiceNotePresenter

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
        let voice = VoiceNoteModel(repos: repos, notes: notes, recorder: SpeechRecorder(), filer: VoiceFiler())
        _voiceNote = State(initialValue: voice)
        voiceHotKeys = Self.registerVoiceHotKeys(voice)
        lifecycle = AppLifecycle(notes: notes)
        panelLaunchAlert = PanelLaunchAlert(repos: repos)
        voicePresenter = VoiceNotePresenter(model: voice)
        // Polling starts with the app and runs while it runs, with or without a window.
        usageModel.start()
        keepAwakeModel.start()
    }

    /// Registers the two voice note shortcuts. A shortcut that cannot be registered is not fatal:
    /// the model says so, and the other shortcut and the rest of the app still work.
    @MainActor
    private static func registerVoiceHotKeys(_ voice: VoiceNoteModel) -> [GlobalHotKey] {
        let toggle = GlobalHotKey(binding: .voiceNote) { voice.toggle() }
        let typing = GlobalHotKey(binding: .typeNote) { voice.startTyping() }
        do {
            try toggle.register()
        } catch {
            voice.hotKeyUnavailable = true
        }
        do {
            try typing.register()
        } catch {
            voice.typeHotKeyUnavailable = true
        }
        return [toggle, typing]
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
            MenuBarPanel(usage: usage, repos: reposModel, sections: sections, voiceNote: voiceNote)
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
