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

    public static func listTmuxWindows() -> String {
        """
        set sep to character id 9
        tell application "iTerm"
            set out to ""
            repeat with w in windows
                set showsTmux to false
                set panePath to ""
                repeat with t in tabs of w
                    repeat with s in sessions of t
                        try
                            tell s
                                set p to (get variable named "tmuxWindowPane")
                            end tell
                            if (p as text) is not "" then
                                set showsTmux to true
                                set pv to ""
                                try
                                    tell s
                                        set pv to (get variable named "path") as text
                                    end tell
                                end try
                                if panePath is "" then set panePath to pv
                            end if
                        end try
                    end repeat
                end repeat
                if showsTmux and (miniaturized of w is false) then
                    set b to bounds of w
                    set out to out & (id of w as text) & sep & (item 1 of b as text) & sep & (item 2 of b as text) & sep & (item 3 of b as text) & sep & (item 4 of b as text) & sep & panePath & linefeed
                end if
            end repeat
            return out
        end tell
        """
    }

    public static func listVisibleWindowFrames() -> String {
        """
        set sep to character id 9
        try
            tell application "iTerm"
                set {ids, bs, ms} to {id, bounds, miniaturized} of windows
            end tell
        on error
            return ""
        end try
        set out to ""
        repeat with i from 1 to count of ids
            if item i of ms is false then
                set b to item i of bs
                set out to out & (item i of ids as text) & sep & (item 1 of b as text) & sep & (item 2 of b as text) & sep & (item 3 of b as text) & sep & (item 4 of b as text) & linefeed
            end if
        end repeat
        return out
        """
    }

    public static func parseWindowFrames(_ text: String) -> [WindowFrame] {
        text.split(whereSeparator: \.isNewline).compactMap { line in
            let parts = line.split(separator: "\t", maxSplits: 5, omittingEmptySubsequences: false).map(String.init)
            guard parts.count >= 5 else { return nil }
            let values = parts[0..<5].compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            guard values.count == 5 else { return nil }
            let path = parts.count == 6 ? parts[5] : ""
            return WindowFrame(windowID: values[0],
                               bounds: WindowBounds(left: values[1], top: values[2], right: values[3], bottom: values[4]),
                               path: path)
        }
    }

    public static func setBounds(_ assignments: [WindowAssignment]) -> String {
        let lines = assignments.map { assignment in
            let b = assignment.bounds
            return "    set bounds of (first window whose id is \(assignment.windowID)) to {\(b.left), \(b.top), \(b.right), \(b.bottom)}"
        }
        return (["tell application \"iTerm\""] + lines + ["end tell"]).joined(separator: "\n")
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
