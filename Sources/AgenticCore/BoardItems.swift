import Foundation

public struct BoardItem: Equatable, Sendable, Identifiable {
    public let repoPath: String
    public let entry: BacklogEntry

    public init(repoPath: String, entry: BacklogEntry) {
        self.repoPath = repoPath
        self.entry = entry
    }

    public var id: String { repoPath + "\n" + entry.key }
    public var title: String { entry.heading }
    public var body: String { entry.body }
}

public enum BoardItems {
    public static func build(backlog: [String: [BacklogEntry]]) -> [BoardItem] {
        let folders = Dictionary(backlog.map { (Repo.canonicalPath($0.key), $0.value) }, uniquingKeysWith: +)
        return folders.keys.sorted().flatMap { folder in
            (folders[folder] ?? []).map { BoardItem(repoPath: folder, entry: $0) }
        }
    }

    public static func matching(_ query: String, in items: [BoardItem]) -> [BoardItem] {
        items.filter { NoteRules.matches(query, text: $0.title + "\n" + $0.body) }
    }

    public static func inRepo(_ repoID: String, of items: [BoardItem], repos: [Repo]) -> [BoardItem] {
        items.filter { BoardRepoPath.repoID(for: $0.repoPath, in: repos) == repoID }
    }

    public static func countByFolder(_ items: [BoardItem]) -> [String: Int] {
        items.reduce(into: [:]) { counts, item in
            counts[Repo.canonicalPath(item.repoPath), default: 0] += 1
        }
    }
}
