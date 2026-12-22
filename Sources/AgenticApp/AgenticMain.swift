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
    @State private var daily: TextFileModel
    @State private var sidePanel: SidePanelModel
    @State private var expansion: RepoExpansion
    @State private var shortcuts: ShortcutSettingsModel
    @State private var keepAwake: KeepAwakeModel
    @State private var lidClosed: LidClosedModel
    private let windowNumberHotKeys: [GlobalHotKey]
    private let lifecycle: AppLifecycle
    private let sidePanelController: SidePanelController
    private let panelLaunchAlert: PanelLaunchAlert
    private let newTaskPanel: NewTaskPanelController
    private let gridAutoArrange: GridAutoArrange
    private let gridDragSwap: GridDragSwap

    init() {
        let repos = ReposModel()
        let dailyModel = TextFileModel(
            locate: { DailyLocation.availableFile(in: repos.repos) },
            repos: { repos.repos },
            recreatesMissing: true
        )
        let sideModel = SidePanelModel(daily: dailyModel, repos: { repos.repos })
        let notes = NotesModel(repos: { repos.repos }, daily: dailyModel)
        let usageModel = UsageModel()
        _model = State(initialValue: notes)
        _reposModel = State(initialValue: repos)
        _usage = State(initialValue: usageModel)
        let boardModel = BoardModel(repos: { repos.repos })
        let sectionModel = SectionModel()
        boardModel.noteLinks = BoardNoteLinks(
            removeSelectedText: { [notes, sideModel] selection in
                if case .file(let url) = selection.place {
                    return sideModel.editor(for: url).removeSelection(selection, in: url)
                }
                return notes.removeStartedSelection(selection)
            },
            createNote: { [notes, sectionModel] repoID, text in
                let failure = notes.createNoteFromBoard(in: repoID, text: text)
                if failure == nil { sectionModel.select(.notes) }
                return failure
            },
            createNoteFromPanel: { [sideModel] repoID, text in sideModel.createNote(in: repoID, text: text) }
        )
        boardModel.openSessionInFolder = { [repos] launch, folder in repos.openSession(launch, folder: folder) }
        _board = State(initialValue: boardModel)
        sideModel.openDraft = { draft in
            Task {
                await boardModel.reload()
                boardModel.beginQuickAdd(draft)
            }
        }
        let taskPanel = NewTaskPanelController(board: boardModel)
        boardModel.showNewTaskPanel = { [weak taskPanel] in taskPanel?.present() }
        newTaskPanel = taskPanel
        _sections = State(initialValue: sectionModel)
        _daily = State(initialValue: dailyModel)
        _expansion = State(initialValue: RepoExpansion())
        let shortcutsModel = ShortcutSettingsModel()
        _shortcuts = State(initialValue: shortcutsModel)
        let keepAwakeModel = KeepAwakeModel()
        _keepAwake = State(initialValue: keepAwakeModel)
        let lidClosedModel = LidClosedModel()
        _lidClosed = State(initialValue: lidClosedModel)
        windowNumberHotKeys = Self.registerWindowNumberHotKeys()
        _sidePanel = State(initialValue: sideModel)
        let sideController = SidePanelController(side: sideModel, shortcuts: shortcutsModel)
        sideController.start()
        sidePanelController = sideController
        lifecycle = AppLifecycle(notes: notes, side: sideModel)
        panelLaunchAlert = PanelLaunchAlert(repos: repos)
        gridAutoArrange = GridAutoArrange(repos: repos)
        gridAutoArrange.start()
        gridDragSwap = GridDragSwap(repos: repos)
        gridDragSwap.start()
        usageModel.start()
        keepAwakeModel.start()
        lidClosedModel.start()
        Foreground.armAtLaunch()
        AgentTestLaunch.openNewTaskPanelIfRequested(newTaskPanel)
        AgentTestLaunch.pasteIntoPanelOnRequest()
        AgentTestLaunch.openSidePanelIfRequested(sideController)
        AgentTestLaunch.showMenuPanelIfRequested(
            MenuBarPanel(usage: usageModel, repos: repos, board: boardModel, newTask: taskPanel)
        )
    }

    @MainActor
    private static func registerWindowNumberHotKeys() -> [GlobalHotKey] {
        guard BuildChannel.current.takesForeground else { return [] }
        return GlobalHotKey.Binding.windowNumbers.map { number, binding in
            let hotKey = GlobalHotKey(binding: binding) { ITermNumberFocus.focus(number: number) }
            try? hotKey.register()
            return hotKey
        }
    }

    var body: some Scene {
        Window(AgenticInfo.appName, id: AgenticWindow.main) {
            ContentView(model: model, board: board, sections: sections, daily: daily,
                        expansion: expansion, keepAwake: keepAwake, lidClosed: lidClosed, repos: reposModel)
        }
        .commands {
            NotesCommands(model: model, board: board, sections: sections, shortcuts: shortcuts)
            SectionCommands(sections: sections, notes: model, board: board, expansion: expansion, shortcuts: shortcuts)
            BoardCommands(sections: sections, shortcuts: shortcuts)
        }

        MenuBarExtra {
            MenuBarPanel(usage: usage, repos: reposModel, board: board, newTask: newTaskPanel)
        } label: {
            UsageMenuLabel(keepAwake: keepAwake, lidClosed: lidClosed,
                           sidePanel: sidePanel, sidePanelController: sidePanelController)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environment(reposModel)
                .environment(shortcuts)
                .environment(keepAwake)
                .environment(lidClosed)
                .environment(usage)
                .environment(sidePanel)
        }
    }
}
