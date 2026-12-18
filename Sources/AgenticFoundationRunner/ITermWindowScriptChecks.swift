import AgenticCore

func iTermWindowScriptChecks() -> [Outcome] {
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
    let lookup = ITermWindowScripts.lookupWindows([34, 12, 34])
    let scripts = [ITermWindowScripts.listVisibleWindowFrames(), lookup]
    let forbidden = ["position", "size", "current window", "close", "delete", "select", "activate", "to quit", "set bounds"]
    var outcomes = [
        expectEqual("iterm window scripts: visible windows script has the exact text",
                    ITermWindowScripts.listVisibleWindowFrames(), visibleScript),
        expectEqual("iterm window scripts: visible windows script asks iTerm once",
                    ITermWindowScripts.listVisibleWindowFrames().components(separatedBy: "tell application \"iTerm\"").count - 1, 1),
        expectEqual("iterm window scripts: visible windows output reads a five-field line into a frame",
                    ITermWindowScripts.parseWindowFrames("12\t10\t20\t500\t600\n"),
                    [WindowFrame(windowID: 12, bounds: WindowBounds(left: 10, top: 20, right: 500, bottom: 600), path: "")]),
        expect("iterm window scripts: the lookup names only the wanted ids, once each, in order",
               lookup.contains("set wanted to {12, 34}"), "the lookup does not list the sorted, unique ids"),
        expect("iterm window scripts: the lookup reads the tmuxWindowPane and path variables",
               lookup.contains("\"tmuxWindowPane\"") && lookup.contains("\"path\""),
               "the lookup does not read both variables"),
        expect("iterm window scripts: the lookup skips windows that are not wanted",
               lookup.contains("if wanted contains wid then"), "the lookup walks sessions of unwanted windows"),
        expect("iterm window scripts: the lookup splits fields with a real tab character, not the iTerm tab class",
               lookup.contains("set sep to character id 9") && !lookup.contains("& tab &"),
               "inside tell iTerm, tab names the tab class"),
    ]
    for word in forbidden {
        outcomes.append(expect("iterm window scripts: no script contains \(word.debugDescription)",
                               scripts.allSatisfy { !$0.contains(word) }, "a script contains \(word)"))
    }
    outcomes += [
        emptyLookupRunsNothing(),
        lookupRunsOsascriptOnce(),
        expectEqual("iterm window lookup: a failed run gives no lookups",
                    ITermWindowScripts.lookups(for: [7], runner: OsascriptRunner { ProcessResult(status: 1, stdout: "7\ttrue\t/x\n", stderr: "boom") }),
                    []),
        expectEqual("iterm window lookup: lines parse to tmux windows with their path and other windows",
                    ITermWindowScripts.parseWindowLookups("12\ttrue\t/Users/x/a:b,c/d\n34\tfalse\t\n"),
                    [WindowLookup(windowID: 12, kind: .tmux(path: "/Users/x/a:b,c/d")),
                     WindowLookup(windowID: 34, kind: .other)]),
        expectEqual("iterm window lookup: a tmux window with no path keeps an empty path",
                    ITermWindowScripts.parseWindowLookups("8\ttrue\t\n"),
                    [WindowLookup(windowID: 8, kind: .tmux(path: ""))]),
        expectEqual("iterm window lookup: malformed lines are skipped",
                    ITermWindowScripts.parseWindowLookups("x\ttrue\t/p\n5\tmaybe\t/p\n6\ttrue\n\n"),
                    []),
        expectEqual("iterm window lookup: empty text gives no lookups", ITermWindowScripts.parseWindowLookups(""), []),
    ]
    return outcomes
}

private func emptyLookupRunsNothing() -> Outcome {
    let runner = OsascriptRunner { ProcessResult(status: 0, stdout: "1\ttrue\t/x\n", stderr: "") }
    _ = ITermWindowScripts.lookups(for: [], runner: runner)
    return expect("iterm window lookup: an empty id list starts no osascript", runner.executable == nil,
                  "osascript was started for no ids")
}

private func lookupRunsOsascriptOnce() -> Outcome {
    let runner = OsascriptRunner { ProcessResult(status: 0, stdout: "7\ttrue\t/Users/x/a\n", stderr: "") }
    let lookups = ITermWindowScripts.lookups(for: [7], runner: runner)
    return expect("iterm window lookup: a run returns the parsed lookup from one osascript run",
                  lookups == [WindowLookup(windowID: 7, kind: .tmux(path: "/Users/x/a"))]
                      && runner.arguments == OsascriptListing.arguments(for: ITermWindowScripts.lookupWindows([7])),
                  "the run gave \(lookups) with arguments \(String(describing: runner.arguments))")
}
