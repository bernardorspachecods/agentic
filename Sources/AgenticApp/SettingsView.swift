import SwiftUI

enum SettingsTab: String, CaseIterable, Identifiable {
    case terminal
    case tasks
    case repositories
    case shortcuts
    case keepAwake
    case lidClosed
    case models

    var id: String { rawValue }

    var title: String {
        switch self {
        case .terminal: Strings.terminalTab
        case .tasks: Strings.tasksTab
        case .repositories: Strings.repositoriesTab
        case .shortcuts: Strings.shortcutsTab
        case .keepAwake: Strings.keepAwakeTab
        case .lidClosed: Strings.lidClosedTab
        case .models: Strings.modelsSettingsTab
        }
    }

    var symbol: String {
        switch self {
        case .terminal: "terminal"
        case .tasks: "text.alignleft"
        case .repositories: "folder"
        case .shortcuts: "keyboard"
        case .keepAwake: "cup.and.saucer"
        case .lidClosed: "laptopcomputer"
        case .models: "cpu"
        }
    }

    @ViewBuilder var view: some View {
        switch self {
        case .terminal: TerminalSettingsTab()
        case .tasks: TasksSettingsTab()
        case .repositories: RepositoriesSettingsTab()
        case .shortcuts: ShortcutSettingsTab()
        case .keepAwake: KeepAwakeSettingsTab()
        case .lidClosed: LidClosedSettingsTab()
        case .models: ModelsSettingsTab()
        }
    }

    static var initial: SettingsTab { allCases[0] }
}

struct SettingsView: View {
    @AppStorage(SettingsKeys.selectedTab) private var storedTab = SettingsTab.initial.rawValue

    private var selection: Binding<SettingsTab> {
        Binding(
            get: { SettingsTab(rawValue: storedTab) ?? SettingsTab.initial },
            set: { storedTab = $0.rawValue }
        )
    }

    var body: some View {
        TabView(selection: selection) {
            ForEach(SettingsTab.allCases) { tab in
                Tab(tab.title, systemImage: tab.symbol, value: tab) {
                    tab.view
                }
            }
        }
        .frame(width: DesignSystem.settingsWidth)
    }
}
