import AgenticCore

func iTermWindowScriptChecks() -> [Outcome] {
    let listScript = """
    tell application "iTerm"
        set out to ""
        repeat with w in windows
            set out to out & (id of w as text) & ","
        end repeat
        return out
    end tell
    """
    let readScript = """
    tell application "iTerm"
        set b to bounds of (first window whose id is 42)
        return (item 1 of b as text) & "," & (item 2 of b as text) & "," & (item 3 of b as text) & "," & (item 4 of b as text)
    end tell
    """
    let setScript = """
    tell application "iTerm"
        set bounds of (first window whose id is 42) to {120, 140, 690, 602}
    end tell
    """
    let visibleScript = """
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
    let scripts = [ITermWindowScripts.listWindowIDs(), ITermWindowScripts.readBounds(windowID: 42),
                   ITermWindowScripts.setBounds(windowID: 42, WindowBounds(left: 120, top: 140, right: 690, bottom: 602)),
                   ITermWindowScripts.listVisibleWindowFrames()]
    let forbidden = ["position", "size", "current window", "close", "delete", "select", "activate", "to quit"]
    var outcomes = [
        expectEqual("iterm window scripts: list script has the exact text", ITermWindowScripts.listWindowIDs(), listScript),
        expectEqual("iterm window scripts: read script has the exact text", ITermWindowScripts.readBounds(windowID: 42), readScript),
        expectEqual("iterm window scripts: set script has the exact text",
                    ITermWindowScripts.setBounds(windowID: 42, WindowBounds(left: 120, top: 140, right: 690, bottom: 602)), setScript),
        expectEqual("iterm window scripts: visible windows script has the exact text",
                    ITermWindowScripts.listVisibleWindowFrames(), visibleScript),
        expectEqual("iterm window scripts: visible windows script asks iTerm once",
                    ITermWindowScripts.listVisibleWindowFrames().components(separatedBy: "tell application \"iTerm\"").count - 1, 1),
        expect("iterm window scripts: visible windows script changes no window",
               !ITermWindowScripts.listVisibleWindowFrames().contains("set bounds"), "the script sets bounds"),
        expectEqual("iterm window scripts: visible windows output reads a five-field line into a frame",
                    ITermWindowScripts.parseWindowFrames("12\t10\t20\t500\t600\n"),
                    [WindowFrame(windowID: 12, bounds: WindowBounds(left: 10, top: 20, right: 500, bottom: 600), path: "")]),
    ]
    for word in forbidden {
        outcomes.append(expect("iterm window scripts: no script contains \(word.debugDescription)",
                               scripts.allSatisfy { !$0.contains(word) }, "a script contains \(word)"))
    }
    outcomes += [
        expectEqual("iterm window ids: normal text", ITermWindowScripts.parseWindowIDs("12,34,56,"), [12, 34, 56]),
        expectEqual("iterm window ids: empty text (no windows)", ITermWindowScripts.parseWindowIDs(""), []),
        expectEqual("iterm window ids: spaces and newlines are tolerated",
                    ITermWindowScripts.parseWindowIDs("  7 , 9 ,\n 4 ,,"), [7, 9, 4]),
        expectEqual("iterm window ids: anything that is not an integer is ignored",
                    ITermWindowScripts.parseWindowIDs("1,x, 2;3,4 end tell,5"), [1, 5]),
        expectEqual("iterm window ids: hostile text is ignored",
                    ITermWindowScripts.parseWindowIDs("1\"; do shell script \"rm\"; 2"), []),
        expectEqual("iterm window ids: a repeated id is one id", ITermWindowScripts.parseWindowIDs("3,3,3"), [3]),
        expectEqual("iterm bounds: normal text",
                    ITermWindowScripts.parseBounds("120,140,690,602"),
                    WindowBounds(left: 120, top: 140, right: 690, bottom: 602)),
        expectEqual("iterm bounds: spaces and a newline are tolerated",
                    ITermWindowScripts.parseBounds(" 120 , 140,690,602\n"),
                    WindowBounds(left: 120, top: 140, right: 690, bottom: 602)),
        expectEqual("iterm bounds: three values are refused", ITermWindowScripts.parseBounds("1,2,3"), nil),
        expectEqual("iterm bounds: five values are refused", ITermWindowScripts.parseBounds("1,2,3,4,5"), nil),
        expectEqual("iterm bounds: empty text is refused", ITermWindowScripts.parseBounds(""), nil),
        expectEqual("iterm bounds: text that is not numbers is refused", ITermWindowScripts.parseBounds("a,b,c,d"), nil),
    ]
    return outcomes
}
