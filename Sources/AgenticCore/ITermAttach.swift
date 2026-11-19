import Foundation

/// The AppleScript that opens one new iTerm window attached to a repo's tmux session. It is text
/// only: nothing here runs it. A later unit decides when to run it.
public enum ITermAttach {
    /// The iTerm profile the window uses. The one place this name is written.
    public static let profileName = "Default"

    /// The script for `tmux -CC attach -t =<session>` (on the user's default tmux server). The
    /// session must match `TmuxSessionName`; the tmux path and every inserted string are escaped.
    public static func script(tmux: URL, session: String) throws -> String {
        try TmuxSessionName.validate(session)
        let attach = shellWord(tmux.path) + " -CC attach -t " + shellWord("=\(session)")
        return """
        tell application "iTerm"
            create window with profile "\(appleScriptText(profileName))" command "\(appleScriptText(attach))"
        end tell
        """
    }

    /// One argument quoted for `sh`: single quotes, with each inner `'` written as `'\''`.
    static func shellWord(_ text: String) -> String {
        "'" + text.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    /// Text for an AppleScript string literal: backslash and double quote are escaped.
    static func appleScriptText(_ text: String) -> String {
        text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
    }
}
