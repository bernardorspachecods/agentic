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
        create window with profile "Default" command "'/opt/homebrew/bin/tmux' -CC attach -t '=agentic-meu-3f2a9c'"
    end tell
    """
    let hardPath = URL(fileURLWithPath: "/opt/my tool/it's \"x\"\\tmux")
    let hard = try ITermAttach.script(tmux: hardPath, session: "agentic-x-000001")
    let expectedHard = #"""
    tell application "iTerm"
        create window with profile "Default" command "'/opt/my tool/it'\\''s \"x\"\\tmux' -CC attach -t '=agentic-x-000001'"
    end tell
    """#
    var outcomes = [
        expectEqual("iterm script: normal session has the exact text", normal, expectedNormal),
        expectEqual("iterm script: profile name is Default", ITermAttach.profileName, "Default"),
        expectEqual("iterm script: tmux path with a space, quote and backslash is escaped",
                    hard, expectedHard),
    ]
    for name in ["main", "agentic-", "agentic-a;b", "agentic-a\"b", "agentic-a b", "agentic-a.b", "agentic-a:b"] {
        outcomes.append(expectError("iterm script: hostile session \(name.debugDescription) is refused",
                                    TmuxError.invalidSession(name)) {
            try ITermAttach.script(tmux: tmux, session: name)
        })
    }
    outcomes.append(expect("iterm script: never detaches, kills, closes or selects, and never names tmux main",
                           !normal.contains("-D") && !normal.contains("kill") && !normal.contains("close")
                               && !normal.contains("select") && !normal.contains("tmux main"),
                           "forbidden word in script"))
    return outcomes
}
