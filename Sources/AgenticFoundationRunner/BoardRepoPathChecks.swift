import Foundation
import AgenticCore

func boardRepoPathChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    let repos = [
        Repo(id: "r1", name: "Alpha", path: boardFolder("alpha")),
        Repo(id: "r2", name: "Beta", path: boardFolder("beta")),
    ]
    outcomes.append(expectEqual("board folder: an entry's folder matches the repo with that folder",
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
    return outcomes
}
