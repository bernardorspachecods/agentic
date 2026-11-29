import SwiftUI

/// The tabs of the Settings window. This enum is the one registry of tabs: adding a tab means one
/// case here (title and symbol) and one view in `view`, and nothing else.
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

    /// The SF Symbol shown on the tab.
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

    /// The content of the tab.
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

    /// The tab an unknown or missing stored value selects: the first one.
    static var initial: SettingsTab { allCases[0] }
}

/// The Settings window: a native tabbed window. The selected tab is remembered across opens. The
/// width is fixed; the height follows the selected tab's content.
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
