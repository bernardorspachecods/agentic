import Foundation

/// The AppleScript text that lists, reads and moves iTerm windows by their integer id, and the
/// parsers for what they print. Text only: nothing here runs a script. Windows are never addressed
/// as "the current window", and the scripts never position by `position` or `size` (iTerm refuses
/// those here); `bounds` is the only property used.
public enum ITermWindowScripts {
    /// A script that evaluates to the ids of all iTerm windows as text, each followed by a comma
    /// (empty text when iTerm has no windows).
    public static func listWindowIDs() -> String {
        """
        tell application "iTerm"
            set out to ""
            repeat with w in windows
                set out to out & (id of w as text) & ","
            end repeat
            return out
        end tell
        """
    }

    /// A script that evaluates to the bounds of one window as "left,top,right,bottom".
    public static func readBounds(windowID: Int) -> String {
        """
        tell application "iTerm"
            set b to bounds of (first window whose id is \(windowID))
            return (item 1 of b as text) & "," & (item 2 of b as text) & "," & (item 3 of b as text) & "," & (item 4 of b as text)
        end tell
        """
    }

    /// A script that sets the bounds of one window by its id.
    public static func setBounds(windowID: Int, _ bounds: WindowBounds) -> String {
        """
        tell application "iTerm"
            set bounds of (first window whose id is \(windowID)) to {\(bounds.left), \(bounds.top), \(bounds.right), \(bounds.bottom)}
        end tell
        """
    }

    /// A script that evaluates to the id of the first iTerm window with a session that shows one of
    /// the given tmux panes (empty text when none does). Read only. An iTerm session that shows a
    /// tmux pane has the variable `tmuxWindowPane` equal to the pane's number; other sessions have
    /// none, so each read is guarded. Only integers are inserted, so no other text reaches the script.
    public static func windowShowingTmuxPanes(_ paneNumbers: [Int]) -> String {
        return """
        tell application "iTerm"
            set wanted to {\(wantedPanes(paneNumbers))}
            repeat with w in windows
                repeat with t in tabs of w
                    repeat with s in sessions of t
                        try
                            tell s
                                set p to (get variable named "tmuxWindowPane")
                            end tell
                            if wanted contains (p as text) then return id of w as text
                        end try
                    end repeat
                end repeat
            end repeat
            return ""
        end tell
        """
    }

    /// A script that makes iTerm the active app, then selects the window and the tab that hold the
    /// first session showing one of the given tmux panes (nothing is selected when none does). It
    /// only selects: nothing is closed, moved or resized. Only integers are inserted.
    public static func selectTabShowingTmuxPanes(_ paneNumbers: [Int]) -> String {
        """
        tell application "iTerm"
            activate
            set wanted to {\(wantedPanes(paneNumbers))}
            repeat with w in windows
                repeat with t in tabs of w
                    repeat with s in sessions of t
                        try
                            tell s
                                set p to (get variable named "tmuxWindowPane")
                            end tell
                            if wanted contains (p as text) then
                                select t
                                select w
                                return
                            end if
                        end try
                    end repeat
                end repeat
            end repeat
        end tell
        """
    }

    /// A script that makes iTerm the active app and selects one window by its id. It selects only
    /// that window; nothing is closed, moved or resized.
    public static func selectWindow(windowID: Int) -> String {
        """
        tell application "iTerm"
            activate
            select window id \(windowID)
        end tell
        """
    }

    /// The pane numbers as AppleScript list items: sorted, no repeats, negative numbers dropped.
    private static func wantedPanes(_ paneNumbers: [Int]) -> String {
        Set(paneNumbers.filter { $0 >= 0 }).sorted().map { "\"\($0)\"" }.joined(separator: ", ")
    }

    /// The window id in the text printed by `windowShowingTmuxPanes(_:)`, or nil when it is empty
    /// or is not exactly one integer.
    public static func parseWindowID(_ text: String) -> Int? {
        Int(text.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    /// The window ids in the text printed by `listWindowIDs()`. Spaces and trailing separators are
    /// tolerated, and anything that is not an integer is ignored.
    public static func parseWindowIDs(_ text: String) -> Set<Int> {
        Set(text.split(separator: ",").compactMap {
            Int($0.trimmingCharacters(in: .whitespacesAndNewlines))
        })
    }

    /// The bounds in the text printed by `readBounds(windowID:)`, or nil when it is not exactly
    /// four integers.
    public static func parseBounds(_ text: String) -> WindowBounds? {
        let parts = text.split(separator: ",", omittingEmptySubsequences: false)
        let values = parts.compactMap { Int($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
        guard parts.count == 4, values.count == 4 else { return nil }
        return WindowBounds(left: values[0], top: values[1], right: values[2], bottom: values[3])
    }
}
