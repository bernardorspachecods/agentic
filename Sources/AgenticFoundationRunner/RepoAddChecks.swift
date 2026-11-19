import Foundation
import AgenticCore

/// `RepoStore.add`: what it accepts, what it refuses, and that it never touches the repo directory.
func repoAddChecks() throws -> [Outcome] {
    try withSandbox { base in
        let alpha = base.appendingPathComponent("Alpha", isDirectory: true)
        try FileManager.default.createDirectory(at: alpha, withIntermediateDirectories: true)
        try write(alpha.appendingPathComponent("keep.txt"), "intacto")
        let beta = base.appendingPathComponent("Beta", isDirectory: true)
        try FileManager.default.createDirectory(at: beta, withIntermediateDirectories: true)
        let plain = base.appendingPathComponent("plain.txt")
        try write(plain, "texto")
        let link = base.appendingPathComponent("alias")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: alpha)
        let store = RepoStore(file: base.appendingPathComponent("store/repos.json"))
        let alphaResolved = alpha.resolvingSymlinksInPath().standardizedFileURL.path
        let before = try directoryNames(alpha)

        var outcomes = [Outcome]()
        let repo = try store.add(path: alpha.path)
        outcomes.append(expectEqual("add: default name is the last path component", repo.name, "Alpha"))
        outcomes.append(expectEqual("add: stored path is the resolved directory", repo.path, alphaResolved))
        outcomes.append(expect("add: stored path is absolute", repo.path.hasPrefix("/")))
        outcomes.append(expectRepoThrows("add: a file is refused as not a directory", .notADirectory(plain.path)) {
            try store.add(path: plain.path)
        })
        let missing = base.appendingPathComponent("missing").path
        outcomes.append(expectRepoThrows("add: a missing path is refused", .pathNotFound(missing)) {
            try store.add(path: missing)
        })
        outcomes.append(expectRepoThrows("add: the same directory through a link is a duplicate", .duplicate(link.path)) {
            try store.add(path: link.path)
        })
        outcomes.append(expectRepoThrows("add: the same directory with a trailing slash is a duplicate",
                                         .duplicate(alpha.path + "/")) {
            try store.add(path: alpha.path + "/")
        })
        outcomes.append(expectRepoThrows("add: a blank name is refused", .blankName) {
            try store.add(path: beta.path, name: "   ")
        })
        outcomes.append(expectEqual("add: a refused add leaves the list at one repo",
                                    try store.list().count, 1))
        let named = try store.add(path: beta.path, name: "  Projeto Beta  ")
        outcomes.append(expectEqual("add: an explicit name is trimmed", named.name, "Projeto Beta"))
        outcomes.append(expectEqual("add: the directory's files are unchanged",
                                    try directoryNames(alpha), before))
        outcomes.append(expect("add: each repo gets its own id", repo.id != named.id))
        return outcomes
    }
}
