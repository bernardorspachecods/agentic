import Foundation
import AgenticCore

/// `TmuxSessionName.validate`: `bkf` session names are accepted; every other shape, including a leading
/// or trailing dash, upper case and a name over 48 characters, is refused.
func tmuxSessionNameChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    for name in ["bkf-app-1f3a", "main", "a", "0", "work-2", String(repeating: "a", count: 48), "agentic-meu-projeto-3f2a9c"] {
        outcomes.append(expect("tmux session name: \(name.debugDescription) is accepted",
                               (try? TmuxSessionName.validate(name)) != nil))
    }
    let hostile = [
        "", "-main", "Main", "main work", "main:1", "main.x", "main;rm", "main$HOME", "main'x", "main\"x",
        "main\nx", "main/x", "main=x", "main\\x", "é", String(repeating: "a", count: 49),
        "agentic-", "main-", "agentic-Upper", "agentic-a b", "agentic-a;b",
    ]
    for name in hostile {
        outcomes.append(expectError("tmux session name: \(name.debugDescription) is refused",
                                    TmuxError.invalidSession(name)) {
            try TmuxSessionName.validate(name)
        })
    }
    return outcomes
}
