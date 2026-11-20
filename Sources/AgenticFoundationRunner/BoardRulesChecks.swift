import Foundation
import AgenticCore

/// The folder match of tasks and backlogs to repos, and the rule that says when the board lists `bkf`.
func boardRulesChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    let repos = [
        Repo(id: "r1", name: "Alpha", path: boardFolder("alpha")),
        Repo(id: "r2", name: "Beta", path: boardFolder("beta")),
    ]
    outcomes.append(expectEqual("board folder: a task's folder matches the repo with that folder",
                                BoardRepoPath.repoID(for: boardFolder("beta"), in: repos), "r2"))
    outcomes.append(expectEqual("board folder: a trailing slash names the same folder",
                                BoardRepoPath.repoID(for: boardFolder("beta") + "/", in: repos), "r2"))
    outcomes.append(expectEqual("board folder: a folder no repo has matches nothing",
                                BoardRepoPath.repoID(for: boardFolder("gamma"), in: repos), nil))
    outcomes.append(expectEqual("board folder: a repo name is not a folder",
                                BoardRepoPath.repoID(for: "Alpha", in: repos), nil))
    outcomes.append(expectEqual("board folder: a matched folder reads as the repo's name",
                                BoardRepoPath.label(for: boardFolder("alpha"), in: repos), "Alpha"))
    outcomes.append(expectEqual("board folder: an unmatched folder reads as its last component",
                                BoardRepoPath.label(for: "/Users/x/Projects/tool", in: repos), "tool"))

    var gate = BoardListGate()
    var asked = 0
    let first = gate.shouldList { asked += 1; return false }
    outcomes.append(expect("board list gate: the first tick lists", first))
    outcomes.append(expectEqual("board list gate: a forced listing does not ask the watch", asked, 0))
    let idle = gate.shouldList { asked += 1; return false }
    outcomes.append(expect("board list gate: an unchanged store does not list", !idle))
    outcomes.append(expectEqual("board list gate: the watch is asked on an idle tick", asked, 1))
    let changed = gate.shouldList { asked += 1; return true }
    outcomes.append(expect("board list gate: a changed store lists", changed))
    gate.force()
    let forced = gate.shouldList { asked += 1; return false }
    outcomes.append(expect("board list gate: a forced tick lists whatever the watch says", forced))
    outcomes.append(expectEqual("board list gate: a forced tick does not ask the watch", asked, 2))
    let after = gate.shouldList { asked += 1; return false }
    outcomes.append(expect("board list gate: the force is taken once", !after))
    return outcomes
}
