import Foundation

public enum SidebarKeyRule {
    public enum Direction: Sendable, Equatable {
        case open, close
    }

    public static func repoIDs(selected: String?, direction: Direction, rows: [SidebarRow]) -> [String] {
        guard let selected else { return [] }
        return changes(in: repoRows(rows).filter { $0.repoID == selected }, direction: direction)
    }

    public static func allRepoIDs(direction: Direction, rows: [SidebarRow]) -> [String] {
        changes(in: repoRows(rows), direction: direction)
    }

    private static func repoRows(_ rows: [SidebarRow]) -> [RepoRow] {
        rows.compactMap { row -> RepoRow? in
            if case .repo(let repo) = row { return repo }
            return nil
        }
    }

    private static func changes(in repos: [RepoRow], direction: Direction) -> [String] {
        let wantsExpanded = direction == .open
        return repos.filter { $0.canToggle && $0.isExpanded != wantsExpanded }.map(\.repoID)
    }
}
