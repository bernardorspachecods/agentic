import Foundation

/// The AppleScript that opens one new iTerm window attached to a repo's tmux session. It is text
/// only: nothing here runs it. A later unit decides when to run it.
public enum ITermAttach {
    /// The script for `tmux -CC attach -t =<session>` (on the user's default tmux server). The
    /// window uses the owner's default iTerm profile, never a profile named here: in control mode
    /// iTerm first shows the window that runs the attach, and a profile other than the owner's
    /// would flash its own colors before the tmux window appears (and again when the session ends).
    /// That window is only the control channel and shows tmux's "tmux mode started / Command Menu"
    /// text while the real windows open, and again for a frame when the session ends. The script
    /// hides that text by setting the text color of that one session to its background color. It
    /// reads the session's id once, right after creating the window, and addresses only that session:
    /// with iTerm's "tabs in the attaching window" preference the tmux tab opens in the same window,
    /// so a lookup of the window's current session could color the tmux tab, and its text with it.
    /// A session whose `tmuxRole` is `client` is left alone; that guard is why the tmux windows keep
    /// their own colors. Known gap: when tmux attaches before the color is set, the control session's
    /// text may be seen for a moment. If iTerm has already buried the control session, the lookup
    /// fails and is ignored; `create window` is outside that `try`, so a failure to open the window still throws.
    /// The session must match `TmuxSessionName`; the tmux path and every inserted string are escaped.
    public static func script(tmux: URL, session: String) throws -> String {
        try TmuxSessionName.validate(session)
        let attach = shellWord(tmux.path) + " -CC attach -t " + shellWord("=\(session)")
        return """
        tell application "iTerm"
            set attachWindow to (create window with default profile command "\(appleScriptText(attach))")
            try
                set attachID to id of current session of attachWindow
                tell (first session of current tab of attachWindow whose id is attachID)
                    set tmuxRole to (get variable named "tmuxRole")
                    if tmuxRole is not "client" then
                        set foreground color to background color
                    end if
                end tell
            end try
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
