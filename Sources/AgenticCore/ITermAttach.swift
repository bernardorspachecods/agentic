import Foundation

/// The AppleScript that opens one new iTerm window attached to a repo's tmux session. It is text
/// only: nothing here runs it. A later unit decides when to run it.
public enum ITermAttach {
    /// The script for `tmux -CC attach -t =<session>` (on the user's default tmux server). The
    /// window uses the owner's default iTerm profile, never a profile named here: in control mode
    /// iTerm first shows the window that runs the attach, and a profile other than the owner's
    /// would flash its own colors before the tmux window appears (and again when the session ends).
    /// That window is only the control channel and shows tmux's "tmux mode started / Command Menu"
    /// text while the real windows open, and again for a frame when the session ends. Its text
    /// color is set to its background color, in the same script, so that text is never seen; the
    /// colors belong to that one session and the tmux windows iTerm opens do not take them.
    /// The session must match `TmuxSessionName`; the tmux path and every inserted string are escaped.
    public static func script(tmux: URL, session: String) throws -> String {
        try TmuxSessionName.validate(session)
        let attach = shellWord(tmux.path) + " -CC attach -t " + shellWord("=\(session)")
        return """
        tell application "iTerm"
            set attachWindow to (create window with default profile command "\(appleScriptText(attach))")
            tell current session of attachWindow
                set foreground color to background color
            end tell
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
