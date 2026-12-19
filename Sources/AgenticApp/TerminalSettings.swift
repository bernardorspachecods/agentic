import AgenticCore
import Foundation

enum SettingsKeys {
    static let terminalColumns = "terminalColumns"
    static let terminalRows = "terminalRows"
    static let gridColumns = "gridColumns"
    static let gridRows = "gridRows"
    static let gridHorizontalOverlap = "gridHorizontalOverlap"
    static let gridVerticalOverlap = "gridVerticalOverlap"
    static let gridGroupByRepo = "gridGroupByRepo"
    static let gridAlwaysForNewWindows = "gridAlwaysForNewWindows"
    static let taskPrefill = "taskPrefill"
    static let gridArrangeOnClose = "gridArrangeOnClose"
    static let gridArrangeOnMove = "gridArrangeOnMove"
    static let gridSwapOnDrag = "gridSwapOnDrag"
    static let selectedTab = "settingsSelectedTab"
    static let shortcutOverrides = "shortcutOverrides"
    static let keepAwakeMode = "keepAwakeMode"
    static let keepAwakeScope = "keepAwakeScope"
    static let menuBarAction = "menuBarAction"
    static let usageShowsClaude = "usageShowsClaude"
    static let usageShowsCodex = "usageShowsCodex"
    static let usageShowsAntigravity = "usageShowsAntigravity"
    static let lidClosedOn = "lidClosedOn"
    static let lidClosedOnBattery = "lidClosedOnBattery"
    static let lidClosedBatteryLimit = "lidClosedBatteryLimit"
    static let lidClosedWake = "lidClosedWake"
    static let lidClosedEngaged = "lidClosedEngaged"
    static let sidePanelEnabled = "sidePanelEnabled"
    static let sidePanelAdded = "sidePanelAdded"
    static let sidePanelSelected = "sidePanelSelected"
}

enum StartTaskKeys {
    static let addChoice = "addTaskChoice"
    static let addRepo = "addTaskRepo"
    static let mode = "startTaskMode"
    static let remoteControl = "startTaskRemoteControl"
    static let removeSelection = "startTaskRemoveSelection"
    static func agent(_ slot: StartSlot) -> String {
        "startTaskAgent.\(slot.rawValue)"
    }
    static func model(_ slot: StartSlot, _ agent: TaskImplementer) -> String {
        "startTaskModel.\(slot.rawValue).\(agent.rawValue)"
    }
    static func effort(_ slot: StartSlot, _ agent: TaskImplementer) -> String {
        "startTaskEffort.\(slot.rawValue).\(agent.rawValue)"
    }
}

enum SectionKeys {
    static let selected = "agenticSelectedSection"
}

enum SidebarKeys {
    static let collapsedRepos = "sidebarCollapsedRepos"
}

enum TaskSettings {
    static func prefill(_ defaults: UserDefaults = .standard) -> String {
        defaults.string(forKey: SettingsKeys.taskPrefill) ?? ""
    }
}

enum TerminalSettings {
    static func current(_ defaults: UserDefaults = .standard) -> TerminalSize {
        TerminalSize.resolved(
            columns: defaults.object(forKey: SettingsKeys.terminalColumns) as? Int,
            rows: defaults.object(forKey: SettingsKeys.terminalRows) as? Int
        )
    }

    static func windowGrid(_ defaults: UserDefaults = .standard) -> WindowGrid {
        WindowGrid.resolved(
            columns: defaults.object(forKey: SettingsKeys.gridColumns) as? Int,
            rows: defaults.object(forKey: SettingsKeys.gridRows) as? Int,
            horizontalOverlap: defaults.object(forKey: SettingsKeys.gridHorizontalOverlap) as? Int,
            verticalOverlap: defaults.object(forKey: SettingsKeys.gridVerticalOverlap) as? Int,
            groupByRepo: defaults.object(forKey: SettingsKeys.gridGroupByRepo) as? Bool
        )
    }

    static let swapOnDragDefault = true

    static func swapsOnDrag(_ defaults: UserDefaults = .standard) -> Bool {
        defaults.object(forKey: SettingsKeys.gridSwapOnDrag) as? Bool ?? swapOnDragDefault
    }

    static func newWindowArrange(repoFolders: [String], _ defaults: UserDefaults = .standard) -> NewWindowArrange {
        NewWindowArrange(
            grid: windowGrid(defaults),
            always: defaults.bool(forKey: SettingsKeys.gridAlwaysForNewWindows),
            repoFolders: repoFolders
        )
    }
}

struct NewWindowArrange {
    let grid: WindowGrid
    let always: Bool
    let repoFolders: [String]
}
