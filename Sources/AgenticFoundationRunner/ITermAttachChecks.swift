import Foundation
import AgenticCore

/// `ITermAttach.script`: the exact text, the escaping, and that a hostile session is refused.
/// The script is compared as text only; nothing runs it.
func itermAttachChecks() throws -> [Outcome] {
    let tmux = URL(fileURLWithPath: "/opt/homebrew/bin/tmux")
    let session = "agentic-meu-3f2a9c"
    let normal = try ITermAttach.script(tmux: tmux, session: session)
    let expectedNormal = """
    tell application "iTerm"
        set attachWindow to (create window with default profile command "'/opt/homebrew/bin/tmux' -CC attach -t '=agentic-meu-3f2a9c'")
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
    let hardPath = URL(fileURLWithPath: "/opt/my tool/it's \"x\"\\tmux")
    let hard = try ITermAttach.script(tmux: hardPath, session: "agentic-x-000001")
    let expectedHard = #"""
    tell application "iTerm"
        set attachWindow to (create window with default profile command "'/opt/my tool/it'\\''s \"x\"\\tmux' -CC attach -t '=agentic-x-000001'")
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
    """#
    var outcomes = [
        expectEqual("iterm script: normal session has the exact text", normal, expectedNormal),
        expect("iterm script: uses the owner's default profile, never a named one",
               normal.contains("with default profile") && !normal.contains("with profile"),
               "named profile in script"),
        expectEqual("iterm script: tmux path with a space, quote and backslash is escaped",
                    hard, expectedHard),
    ]
    for name in ["-main", "agentic-", "agentic-a;b", "agentic-a\"b", "agentic-a b", "agentic-a.b", "agentic-a:b"] {
        outcomes.append(expectError("iterm script: hostile session \(name.debugDescription) is refused",
                                    TmuxError.invalidSession(name)) {
            try ITermAttach.script(tmux: tmux, session: name)
        })
    }
    outcomes.append(expect("iterm script: hides the attach window's text only, on its own session",
                           normal.contains("set foreground color to background color")
                               && !normal.contains("set background color"),
                           "color change missing or too broad"))
    // The color change must sit inside the client guard, on the session the script read, never on
    // `current session`: with "tabs in the attaching window" that is the tmux tab.
    let colorAt = normal.range(of: "set foreground color to background color")?.lowerBound
    let guardAt = normal.range(of: "if tmuxRole is not \"client\" then")?.lowerBound
    let guardEnd = normal.range(of: "end if")?.lowerBound
    let colorInsideGuard: Bool = {
        guard let guardAt, let colorAt, let guardEnd else { return false }
        return guardAt < colorAt && colorAt < guardEnd
    }()
    outcomes.append(expect("iterm script: colors only the session it read, and only outside tmux clients",
                           colorInsideGuard && !normal.contains("tell current session")
                               && normal.contains("tell (first session of current tab of attachWindow whose id is attachID)"),
                           "color change addressed to current session or outside the client guard"))
    outcomes.append(expect("iterm script: never detaches, kills, closes or selects, and never names tmux main",
                           !normal.contains("-D") && !normal.contains("kill") && !normal.contains("close")
                               && !normal.contains("select") && !normal.contains("tmux main"),
                           "forbidden word in script"))
    return outcomes
}
