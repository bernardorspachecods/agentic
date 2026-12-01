import Foundation

public enum ITermAttach {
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

    static func shellWord(_ text: String) -> String {
        "'" + text.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    static func appleScriptText(_ text: String) -> String {
        text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
    }
}
