import Foundation

/// Matches the folders of `bkf` tasks and backlogs to the app's repos. Two paths name the same folder
/// when their `Repo.canonicalPath` values are equal.
public enum BoardRepoPath {
    /// The id of the repo whose folder is `path`, or nil when no repo has that folder.
    public static func repoID(for path: String, in repos: [Repo]) -> String? {
        let folder = Repo.canonicalPath(path)
        return repos.first { Repo.canonicalPath($0.path) == folder }?.id
    }

    /// The name a card shows for `path`: the name of the repo whose folder it is, else the folder's last component.
    public static func label(for path: String, in repos: [Repo]) -> String {
        if let id = repoID(for: path, in: repos), let repo = repos.first(where: { $0.id == id }) {
            return repo.name
        }
        let name = URL(fileURLWithPath: path).lastPathComponent
        return name.isEmpty ? path : name
    }
}

/// Decides when the board lists `bkf` again. A listing runs on the first tick, after a resume and after a
/// gesture, and otherwise only when the store watch reports a change, so an idle board runs no process.
public struct BoardListGate: Sendable {
    private var forced = true

    public init() {}

    /// The next tick lists again, whatever the watch says.
    public mutating func force() {
        forced = true
    }

    /// True when this tick should list. `storeChanged` is asked only when no listing is forced; a forced
    /// listing is taken once and then the watch decides again.
    public mutating func shouldList(storeChanged: () -> Bool) -> Bool {
        if forced {
            forced = false
            return true
        }
        return storeChanged()
    }
}
