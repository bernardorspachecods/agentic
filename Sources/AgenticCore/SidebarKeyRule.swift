import Foundation

/// The keyboard rule of the repo sidebars: which repos a Left or Right press opens or closes. Pure: the rows
/// come from `SidebarRows`, so the rule sees the same `canToggle` and `isExpanded` the chevrons use. A repo
/// changes only when its row can toggle and is not already in the direction's state.
public enum SidebarKeyRule {
    public enum Direction: Sendable, Equatable {
        case open, close
    }

    /// The repo ids a press changes for the repo `selected` names: its id when that row can toggle and is in
    /// the other state, otherwise empty. Empty too when nothing is selected (nil), or the id is no repo row
    /// in `rows`, as when the Notes list shows Daily or a search hides the repo.
    public static func repoIDs(selected: String?, direction: Direction, rows: [SidebarRow]) -> [String] {
        guard let selected else { return [] }
        return changes(in: repoRows(rows).filter { $0.repoID == selected }, direction: direction)
    }

    /// The repo ids that every repo row would change in `direction`: Expand All opens and Collapse All
    /// closes. Only rows that can toggle and are in the other state are listed, in row order.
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
