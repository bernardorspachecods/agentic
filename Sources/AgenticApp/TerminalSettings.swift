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
