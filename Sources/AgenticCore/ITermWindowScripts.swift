import Foundation

public enum ITermWindowScripts {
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

    public static func readBounds(windowID: Int) -> String {
        """
        tell application "iTerm"
            set b to bounds of (first window whose id is \(windowID))
            return (item 1 of b as text) & "," & (item 2 of b as text) & "," & (item 3 of b as text) & "," & (item 4 of b as text)
        end tell
        """
    }

    public static func setBounds(windowID: Int, _ bounds: WindowBounds) -> String {
        """
        tell application "iTerm"
            set bounds of (first window whose id is \(windowID)) to {\(bounds.left), \(bounds.top), \(bounds.right), \(bounds.bottom)}
        end tell
        """
    }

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

    public static func selectWindow(windowID: Int) -> String {
        """
        tell application "iTerm"
            activate
            select window id \(windowID)
        end tell
        """
    }

    private static func wantedPanes(_ paneNumbers: [Int]) -> String {
        Set(paneNumbers.filter { $0 >= 0 }).sorted().map { "\"\($0)\"" }.joined(separator: ", ")
    }

    public static func parseWindowID(_ text: String) -> Int? {
        Int(text.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    public static func parseWindowIDs(_ text: String) -> Set<Int> {
        Set(text.split(separator: ",").compactMap {
            Int($0.trimmingCharacters(in: .whitespacesAndNewlines))
        })
    }

    public static func parseBounds(_ text: String) -> WindowBounds? {
        let parts = text.split(separator: ",", omittingEmptySubsequences: false)
        let values = parts.compactMap { Int($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
        guard parts.count == 4, values.count == 4 else { return nil }
        return WindowBounds(left: values[0], top: values[1], right: values[2], bottom: values[3])
    }
}
