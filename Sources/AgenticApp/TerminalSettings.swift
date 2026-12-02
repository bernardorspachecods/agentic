import AgenticCore
import Foundation

enum SettingsKeys {
    static let terminalColumns = "terminalColumns"
    static let terminalRows = "terminalRows"
    static let terminalPosition = "terminalPosition"
    static let terminalPositionX = "terminalPositionX"
    static let terminalPositionY = "terminalPositionY"
    static let gridColumns = "gridColumns"
    static let gridRows = "gridRows"
    static let gridHorizontalOverlap = "gridHorizontalOverlap"
    static let gridVerticalOverlap = "gridVerticalOverlap"
    static let gridGroupByRepo = "gridGroupByRepo"
    static let selectedTab = "settingsSelectedTab"
    static let shortcutOverrides = "shortcutOverrides"
    static let keepAwakeMode = "keepAwakeMode"
    static let keepAwakeScope = "keepAwakeScope"
    static let menuBarAction = "menuBarAction"
    static let boardToDoWidth = "boardToDoColumnWidth"
    static let boardToMergeWidth = "boardToMergeColumnWidth"
    static let boardToDoResetWidth = "boardToDoResetWidth"
    static let boardToMergeResetWidth = "boardToMergeResetWidth"
    static let usageShowsClaude = "usageShowsClaude"
    static let usageShowsCodex = "usageShowsCodex"
}

enum StartTaskKeys {
    static let addChoice = "addTaskChoice"
    static let addRepo = "addTaskRepo"
    static let mode = "startTaskMode"
    static let sessionRole = "startTaskSessionRole"
    static let independent = "startTaskIndependent"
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

    static func placement(_ defaults: UserDefaults = .standard) -> WindowPlacement {
        WindowPlacement(
            storage: defaults.string(forKey: SettingsKeys.terminalPosition),
            customX: defaults.object(forKey: SettingsKeys.terminalPositionX) as? Int,
            customY: defaults.object(forKey: SettingsKeys.terminalPositionY) as? Int
        )
    }
}
