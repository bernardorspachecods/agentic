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
