import Foundation
import AgenticCore

/// Insertion order, persistence across a new `RepoStore` on the same file, and the empty list.
func repoListChecks() throws -> [Outcome] {
    try withSandbox { base in
        let file = base.appendingPathComponent("store/repos.json")
        let emptyStore = RepoStore(file: file)
        var outcomes = [expect("list: a missing file is an empty list", try emptyStore.list().isEmpty)]
        let store = RepoStore(file: file)
        for name in ["One", "Two", "Three"] {
            let dir = base.appendingPathComponent(name, isDirectory: true)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            try store.add(path: dir.path)
        }
        outcomes.append(expectEqual("list: insertion order is kept",
                                    try store.list().map(\.name), ["One", "Two", "Three"]))
        let reopened = RepoStore(file: file)
        outcomes.append(expectEqual("list: a new store on the same file shows the same order",
                                    try reopened.list().map(\.name), ["One", "Two", "Three"]))
        outcomes.append(expectEqual("list: persisted repos equal the added ones",
                                    try reopened.list(), try store.list()))
        return outcomes
    }
}

/// `rename` and `remove`: the list changes, the id stays, unknown ids throw, files are untouched.
func repoRenameRemoveChecks() throws -> [Outcome] {
    try withSandbox { base in
        let dir = base.appendingPathComponent("Alpha", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try write(dir.appendingPathComponent("keep.txt"), "intacto")
        let store = RepoStore(file: base.appendingPathComponent("store/repos.json"))
        let repo = try store.add(path: dir.path)
        var outcomes = [Outcome]()

        let renamed = try store.rename(id: repo.id, to: "Novo Nome")
        outcomes.append(expectEqual("rename: the name changes", try store.list().first?.name, "Novo Nome"))
        outcomes.append(expectEqual("rename: the id is kept", renamed.id, repo.id))
        outcomes.append(expectRepoThrows("rename: an unknown id throws", .unknownRepo("nope")) {
            try store.rename(id: "nope", to: "X")
        })
        outcomes.append(expectRepoThrows("rename: a blank name throws", .blankName) {
            try store.rename(id: repo.id, to: " \n ")
        })
        outcomes.append(expectEqual("rename: a refused rename keeps the name",
                                    try store.list().first?.name, "Novo Nome"))

        outcomes.append(expectRepoThrows("remove: an unknown id throws", .unknownRepo("nope")) {
            try store.remove(id: "nope")
        })
        try store.remove(id: repo.id)
        outcomes.append(expect("remove: the repo leaves the list", try store.list().isEmpty))
        outcomes.append(expect("remove: the directory still exists", exists(dir)))
        outcomes.append(expectEqual("remove: the directory's files are untouched",
                                    contents(dir.appendingPathComponent("keep.txt")), "intacto"))
        return outcomes
    }
}

/// A repo whose directory is gone stays in the list and reports itself unavailable.
func repoUnavailableChecks() throws -> [Outcome] {
    try withSandbox { base in
        let dir = base.appendingPathComponent("Gone", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let store = RepoStore(file: base.appendingPathComponent("store/repos.json"))
        let repo = try store.add(path: dir.path)
        var outcomes = [expect("unavailable: an existing directory is available", repo.isAvailable)]
        try FileManager.default.removeItem(at: dir)
        let listed = try store.list()
        outcomes.append(expectEqual("unavailable: the repo stays in the list", listed.map(\.id), [repo.id]))
        outcomes.append(expect("unavailable: a missing directory is not available", !listed[0].isAvailable))
        let file = base.appendingPathComponent("plain.txt")
        try write(file, "x")
        let plainRepo = Repo(id: "x", name: "f", path: file.path)
        outcomes.append(expect("unavailable: a file is not a directory", !plainRepo.isAvailable))
        return outcomes
    }
}
