import Foundation

public enum BoardRepoPath {
    public static func repoID(for path: String, in repos: [Repo]) -> String? {
        let folder = Repo.canonicalPath(path)
        return repos.first { Repo.canonicalPath($0.path) == folder }?.id
    }

    public static func label(for path: String, in repos: [Repo]) -> String {
        if let id = repoID(for: path, in: repos), let repo = repos.first(where: { $0.id == id }) {
            return repo.name
        }
        let name = URL(fileURLWithPath: path).lastPathComponent
        return name.isEmpty ? path : name
    }
}

public struct BoardListGate: Sendable {
    private var forced = true

    public init() {}

    public mutating func force() {
        forced = true
    }

    public mutating func shouldList(storeChanged: () -> Bool) -> Bool {
        if forced {
            forced = false
            return true
        }
        return storeChanged()
    }
}
