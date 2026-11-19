import AgenticCore
import Foundation

/// The user defaults keys of the Settings window. Defined once, here, for both the window and the
/// launch path.
enum SettingsKeys {
    static let terminalColumns = "terminalColumns"
    static let terminalRows = "terminalRows"
}

/// Reads the terminal size the owner chose. Every launch calls this, so a change applies to the
/// next launch without a restart.
enum TerminalSettings {
    static func current(_ defaults: UserDefaults = .standard) -> TerminalSize {
        TerminalSize.resolved(
            columns: defaults.object(forKey: SettingsKeys.terminalColumns) as? Int,
            rows: defaults.object(forKey: SettingsKeys.terminalRows) as? Int
        )
    }
}
