import Foundation
import AgenticCore

/// Alphabetical order, persistence across a new `RepoStore` on the same file, and the empty list.
func repoListChecks() throws -> [Outcome] {
    try withSandbox { base in
        let file = base.appendingPathComponent("store/repos.json")
        let emptyStore = RepoStore(file: file)
        var outcomes = [expect("list: a missing file is an empty list", try emptyStore.list().isEmpty)]
        let store = RepoStore(file: file)
        for name in ["Two", "One", "Three"] {
            let dir = base.appendingPathComponent(name, isDirectory: true)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            try store.add(path: dir.path)
        }
        outcomes.append(expectEqual("list: alphabetical, not insertion order",
                                    try store.list().map(\.name), ["One", "Three", "Two"]))
        let reopened = RepoStore(file: file)
        outcomes.append(expectEqual("list: a new store on the same file shows the same order",
                                    try reopened.list().map(\.name), ["One", "Three", "Two"]))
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

/// `Repo.sorted`: case and accents ignored, numbers read as numbers, ties broken by path then id, and
/// a file in any other order is listed sorted.
func repoOrderChecks() throws -> [Outcome] {
    func repo(_ id: String, _ name: String, _ path: String = "/p") -> Repo { Repo(id: id, name: name, path: path) }
    var outcomes = [Outcome]()
    let mixed = [repo("1", "beta"), repo("2", "Alpha"), repo("3", "álamo"), repo("4", "Zeta"), repo("5", "alpha2")]
    outcomes.append(expectEqual("order: case and accents are ignored",
                                Repo.sorted(mixed).map(\.name), ["álamo", "Alpha", "alpha2", "beta", "Zeta"]))
    let numbered = [repo("1", "repo10"), repo("2", "repo2"), repo("3", "repo1")]
    outcomes.append(expectEqual("order: digit runs are numbers",
                                Repo.sorted(numbered).map(\.name), ["repo1", "repo2", "repo10"]))
    let same = [repo("b", "same", "/z"), repo("c", "same", "/a"), repo("a", "same", "/a")]
    outcomes.append(expectEqual("order: same name goes by path, then id",
                                Repo.sorted(same).map(\.id), ["a", "c", "b"]))
    outcomes.append(expectEqual("order: the order does not depend on the input order",
                                Repo.sorted(mixed.reversed()).map(\.id), Repo.sorted(mixed).map(\.id)))
    return try withSandbox { base in
        let file = base.appendingPathComponent("store/repos.json")
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode([repo("1", "Zed"), repo("2", "Abe")]).write(to: file)
        let store = RepoStore(file: file)
        outcomes.append(expectEqual("order: a hand-ordered file is listed sorted",
                                    try store.list().map(\.name), ["Abe", "Zed"]))
        let dir = base.appendingPathComponent("Mid", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let added = try store.add(path: dir.path)
        outcomes.append(expectEqual("order: an added repo lands in its place",
                                    try store.list().map(\.name), ["Abe", "Mid", "Zed"]))
        try store.rename(id: added.id, to: "Aaa")
        outcomes.append(expectEqual("order: a renamed repo moves",
                                    try store.list().map(\.name), ["Aaa", "Abe", "Zed"]))
        return outcomes
    }
}
