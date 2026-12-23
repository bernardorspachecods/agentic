import Foundation

public enum RepoFolder {
    public static func key(for path: String, folders: [String]) -> String? {
        let parts = components(path)
        guard !parts.isEmpty else { return nil }
        let owner = folders.map(components)
            .filter { !$0.isEmpty && parts.starts(with: $0) }
            .max { $0.count < $1.count }
        if let owner { return join(owner) }
        if let worktree = worktreeStart(parts) { return join(Array(parts[..<worktree])) }
        return join(parts)
    }

    private static func components(_ path: String) -> [String] {
        path.split(separator: "/").map(String.init)
    }

    private static func worktreeStart(_ parts: [String]) -> Int? {
        parts.indices.first { index in
            index + 2 < parts.count && parts[index] == ".claude" && parts[index + 1] == "worktrees"
        }
    }

    private static func join(_ parts: [String]) -> String {
        "/" + parts.joined(separator: "/")
    }
}
