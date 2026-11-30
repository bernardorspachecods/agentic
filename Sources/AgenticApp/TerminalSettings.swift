import AgenticCore
import Foundation

/// The user defaults keys of the Settings window. Defined once, here, for both the window and the
/// launch path.
enum SettingsKeys {
    static let terminalColumns = "terminalColumns"
    static let terminalRows = "terminalRows"
    static let terminalPosition = "terminalPosition"
    static let terminalPositionX = "terminalPositionX"
    static let terminalPositionY = "terminalPositionY"
    /// The raw value of the Settings tab last selected.
    static let selectedTab = "settingsSelectedTab"
    /// The shortcuts the owner changed: action id to binding text (see `ShortcutSettings`).
    static let shortcutOverrides = "shortcutOverrides"
    /// When Keep Awake holds the Mac: the raw value of `KeepAwakeMode` (a missing value means never).
    static let keepAwakeMode = "keepAwakeMode"
    /// The Keep Awake scope: the raw value of `KeepAwakeScope`.
    static let keepAwakeScope = "keepAwakeScope"
    /// What a repo in the menu bar does: the raw value of `MenuBarAction` (a missing value means start).
    static let menuBarAction = "menuBarAction"
    /// The width of the board's To-do column, in points (see `BoardColumnWidths`); missing means the default.
    static let boardToDoWidth = "boardToDoColumnWidth"
    /// The width of the board's To be merged column, in points; missing means the default.
    static let boardToMergeWidth = "boardToMergeColumnWidth"
    /// The reset widths of the board's side columns, in points, set on the Board tab of Settings: used when
    /// no width is dragged, and what Reset Column Widths returns to. Missing means the default.
    static let boardToDoResetWidth = "boardToDoResetWidth"
    static let boardToMergeResetWidth = "boardToMergeResetWidth"
    /// Whether the menu bar panel shows each provider's usage (see `UsageVisibility`); missing means its default.
    static let usageShowsClaude = "usageShowsClaude"
    static let usageShowsCodex = "usageShowsCodex"
}

/// The user defaults keys of the Start Task sheet, defined once next to `SettingsKeys`. The keys of a slot
/// (session or other) and of an agent are built from their names, so each keeps its own last values.
enum StartTaskKeys {
    /// The To-do or Task choice the New To-do sheet opened on last.
    static let addChoice = "addTaskChoice"
    /// The repo of the last to-do added or started through the New To-do sheet.
    static let addRepo = "addTaskRepo"
    static let mode = "startTaskMode"
    static let sessionRole = "startTaskSessionRole"
    static let independent = "startTaskIndependent"
    static let remoteControl = "startTaskRemoteControl"
    /// The "Remove selected text from note" toggle of the New To-do sheet's Task choice; missing means on.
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

/// The user defaults key of the window section last shown, defined once next to the other keys.
enum SectionKeys {
    static let selected = "agenticSelectedSection"
}

/// The user defaults key of the sidebar's collapsed repos, defined once next to the other keys.
enum SidebarKeys {
    static let collapsedRepos = "sidebarCollapsedRepos"
}

/// Reads the terminal size and window position the owner chose. Every launch calls these, so a
/// change applies to the next launch without a restart.
enum TerminalSettings {
    static func current(_ defaults: UserDefaults = .standard) -> TerminalSize {
        TerminalSize.resolved(
            columns: defaults.object(forKey: SettingsKeys.terminalColumns) as? Int,
            rows: defaults.object(forKey: SettingsKeys.terminalRows) as? Int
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
