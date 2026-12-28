import AgenticCore
import SwiftUI

@main
struct AgenticMain: App {
    @NSApplicationDelegateAdaptor(AgenticAppDelegate.self) private var appDelegate
    @State private var reposModel: ReposModel
    @State private var usage: UsageModel
    @State private var newTaskModel: NewTaskModel
    @State private var sidePanel: SidePanelModel
    @State private var shortcuts: ShortcutSettingsModel
    @State private var keepAwake: KeepAwakeModel
    @State private var lidClosed: LidClosedModel
    @State private var devlabLights: DevlabLightsModel
    private let windowNumberHotKeys: [GlobalHotKey]
    private let lifecycle: AppLifecycle
    private let sidePanelController: SidePanelController
    private let newTaskPanel: NewTaskPanelController
    private let gridAutoArrange: GridAutoArrange
    private let gridDragSwap: GridDragSwap

    init() {
        TextViewRelayout.armAtLaunch()
        CopyOnSelect.armAtLaunch()
        CaretFollow.armAtLaunch()
        let repos = ReposModel()
        let dailyModel = TextFileModel(
            locate: { DailyLocation.availableFile(in: repos.repos) },
            repos: { repos.repos },
            recreatesMissing: true
        )
        let sideModel = SidePanelModel(daily: dailyModel, repos: { repos.repos })
        let usageModel = UsageModel()
        _reposModel = State(initialValue: repos)
        _usage = State(initialValue: usageModel)
        let newTaskModel = NewTaskModel(repos: { repos.repos })
        newTaskModel.noteLinks = NewTaskNoteLinks(
            removeSelectedText: { [sideModel] selection in
                guard case .file(let url) = selection.place else { return false }
                return sideModel.editor(for: url).removeSelection(selection, in: url)
            },
            createNoteFromPanel: { [sideModel] repoID, text in sideModel.createNote(in: repoID, text: text) }
        )
        _newTaskModel = State(initialValue: newTaskModel)
        sideModel.openDraft = { [newTaskModel] draft in newTaskModel.beginQuickAdd(draft) }
        let taskPanel = NewTaskPanelController(model: newTaskModel)
        newTaskModel.showNewTaskPanel = { [weak taskPanel] in taskPanel?.present() }
        newTaskPanel = taskPanel
        let shortcutsModel = ShortcutSettingsModel()
        _shortcuts = State(initialValue: shortcutsModel)
        let keepAwakeModel = KeepAwakeModel()
        _keepAwake = State(initialValue: keepAwakeModel)
        let lidClosedModel = LidClosedModel()
        _lidClosed = State(initialValue: lidClosedModel)
        let devlabLightsModel = DevlabLightsModel()
        _devlabLights = State(initialValue: devlabLightsModel)
        windowNumberHotKeys = Self.registerWindowNumberHotKeys()
        _sidePanel = State(initialValue: sideModel)
        let sideController = SidePanelController(side: sideModel, shortcuts: shortcutsModel)
        sideController.start()
        sidePanelController = sideController
        lifecycle = AppLifecycle(side: sideModel)
        gridAutoArrange = GridAutoArrange()
        gridAutoArrange.start()
        gridDragSwap = GridDragSwap()
        gridDragSwap.start()
        usageModel.start()
        keepAwakeModel.start()
        lidClosedModel.start()
        Foreground.armAtLaunch()
        AgentTestLaunch.openNewTaskPanelIfRequested(newTaskPanel)
        AgentTestLaunch.pasteIntoPanelOnRequest()
        AgentTestLaunch.openSidePanelIfRequested(sideController)
        AgentTestLaunch.showMenuPanelIfRequested(
            MenuBarPanel(usage: usageModel, repos: repos, newTaskModel: newTaskModel, newTask: taskPanel,
                         devlabLights: devlabLightsModel)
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
        MenuBarExtra {
            MenuBarPanel(usage: usage, repos: reposModel, newTaskModel: newTaskModel, newTask: newTaskPanel,
                         devlabLights: devlabLights)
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
                .environment(devlabLights)
                .environment(usage)
                .environment(sidePanel)
        }
    }
}
