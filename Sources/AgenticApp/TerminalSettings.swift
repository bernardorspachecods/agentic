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
}

/// The user defaults keys of the Start Task sheet, defined once next to `SettingsKeys`. The per-agent
/// keys are built from the agent's raw value, so each agent keeps its own last values.
enum StartTaskKeys {
    static let implementer = "startTaskImplementer"
    static let mode = "startTaskMode"
    static func model(_ implementer: TaskImplementer) -> String {
        "startTaskModel.\(implementer.rawValue)"
    }
    static func effort(_ implementer: TaskImplementer) -> String {
        "startTaskEffort.\(implementer.rawValue)"
    }
    static func reviewer(_ implementer: TaskImplementer) -> String {
        "startTaskReviewer.\(implementer.rawValue)"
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
