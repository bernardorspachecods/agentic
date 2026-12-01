import SwiftUI

enum SettingsTab: String, CaseIterable, Identifiable {
    case terminal
    case repositories
    case shortcuts
    case keepAwake
    case models
    case board

    var id: String { rawValue }

    var title: String {
        switch self {
        case .terminal: Strings.terminalTab
        case .repositories: Strings.repositoriesTab
        case .shortcuts: Strings.shortcutsTab
        case .keepAwake: Strings.keepAwakeTab
        case .models: Strings.modelsSettingsTab
        case .board: Strings.boardSettingsTab
        }
    }

    var symbol: String {
        switch self {
        case .terminal: "terminal"
        case .repositories: "folder"
        case .shortcuts: "keyboard"
        case .keepAwake: "cup.and.saucer"
        case .models: "cpu"
        case .board: "rectangle.split.3x1"
        }
    }

    @ViewBuilder var view: some View {
        switch self {
        case .terminal: TerminalSettingsTab()
        case .repositories: RepositoriesSettingsTab()
        case .shortcuts: ShortcutSettingsTab()
        case .keepAwake: KeepAwakeSettingsTab()
        case .models: ModelsSettingsTab()
        case .board: BoardSettingsTab()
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
