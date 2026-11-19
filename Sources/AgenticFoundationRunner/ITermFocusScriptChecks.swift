import AgenticCore

/// The two `ITermWindowScripts` that bring a repo's window forward: the exact text of the find and
/// the select script, what they must not contain, and the parser of the find script's answer.
/// Nothing runs the scripts.
func iTermFocusScriptChecks() -> [Outcome] {
    let findScript = """
    tell application "iTerm"
        set wanted to {"36", "40"}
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
    let selectScript = """
    tell application "iTerm"
        activate
        select window id 42
    end tell
    """
    let find = ITermWindowScripts.windowShowingTmuxPanes([40, 36, 36])
    let select = ITermWindowScripts.selectWindow(windowID: 42)
    let forbidden = ["position", "origin", "size", "bounds", "current window", "close", "delete", "to quit", "write", "create"]
    var outcomes = [
        expectEqual("iterm focus scripts: find script has the exact text (sorted, no repeats)", find, findScript),
        expectEqual("iterm focus scripts: select script has the exact text", select, selectScript),
        expectEqual("iterm focus scripts: no pane numbers is an empty list",
                    ITermWindowScripts.windowShowingTmuxPanes([]).contains("set wanted to {}"), true),
        expectEqual("iterm focus scripts: a negative pane number is dropped",
                    ITermWindowScripts.windowShowingTmuxPanes([-1, 5]).contains("set wanted to {\"5\"}"), true),
        expect("iterm focus scripts: the find script never selects or activates",
               !find.contains("select") && !find.contains("activate"), "the find script changes iTerm"),
    ]
    for word in forbidden {
        outcomes.append(expect("iterm focus scripts: neither script contains \(word.debugDescription)",
                               !find.contains(word) && !select.contains(word), "a script contains \(word)"))
    }
    outcomes += [
        expectEqual("iterm window id: one id", ITermWindowScripts.parseWindowID("1234"), 1234),
        expectEqual("iterm window id: whitespace is tolerated", ITermWindowScripts.parseWindowID(" 77\n"), 77),
        expectEqual("iterm window id: empty text (none found)", ITermWindowScripts.parseWindowID(""), nil),
        expectEqual("iterm window id: two ids are refused", ITermWindowScripts.parseWindowID("1,2"), nil),
        expectEqual("iterm window id: hostile text is refused",
                    ITermWindowScripts.parseWindowID("1\"; do shell script \"rm\""), nil),
    ]
    return outcomes
}
