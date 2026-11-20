import Foundation

/// The identity of a sidebar row, unique within its list: a repo row is its repo id, a note row its
/// `NoteKey`, a board column row its repo id and column.
public enum SidebarRowID: Hashable, Sendable {
    case repo(String)
    case note(NoteKey)
    case column(repoID: String, status: BkfStatus)
}

/// A repo's row: its name, the number at its trailing side, and whether its child rows are listed.
public struct RepoRow: Equatable, Sendable {
    public let repoID: String
    public let name: String
    public let count: Int
    public let needsAttention: Bool
    /// True while the child rows follow this row.
    public let isExpanded: Bool
    /// True when at least one child row would be listed while expanded. Without one the row has no chevron.
    public let hasChildren: Bool
    /// False while the expansion cannot change: while a search forces every repo open, or while the repo
    /// has no child row to show.
    public let canToggle: Bool

    public init(repoID: String, name: String, count: Int, needsAttention: Bool, isExpanded: Bool,
                hasChildren: Bool, canToggle: Bool) {
        self.repoID = repoID
        self.name = name
        self.count = count
        self.needsAttention = needsAttention
        self.isExpanded = isExpanded
        self.hasChildren = hasChildren
        self.canToggle = canToggle
    }
}

/// One row of a sidebar. Both sidebars are one flat list of these, in order; a child row follows its
/// repo row only while that repo is expanded.
public enum SidebarRow: Equatable, Identifiable, Sendable {
    case repo(RepoRow)
    case note(NoteKey, title: String)
    case column(repoID: String, status: BkfStatus, count: Int, needsAttention: Bool)

    public var id: SidebarRowID {
        switch self {
        case .repo(let row): return .repo(row.repoID)
        case .note(let key, _): return .note(key)
        case .column(let repoID, let status, _, _): return .column(repoID: repoID, status: status)
        }
    }
}

/// The rows of the two sidebars. Pure: the sections or repos come from the caller, and the expansion
/// is passed as the set of collapsed repo ids, the same set `RepoExpansion` keeps.
public enum SidebarRows {
    /// The Notes sidebar: each section's repo row, then its notes, newest first, while the repo is
    /// expanded. While `searching`, every repo is expanded and cannot be collapsed. A repo with no note
    /// has no child rows and cannot toggle.
    public static func notes(sections: [RepoSection], collapsed: Set<String>, searching: Bool) -> [SidebarRow] {
        sections.flatMap { section -> [SidebarRow] in
            let repoID = section.repo.id
            let hasChildren = !section.notes.isEmpty
            let isExpanded = searching || !collapsed.contains(repoID)
            let row = SidebarRow.repo(RepoRow(repoID: repoID, name: section.repo.name, count: section.notes.count,
                                              needsAttention: false, isExpanded: isExpanded,
                                              hasChildren: hasChildren, canToggle: hasChildren && !searching))
            guard isExpanded else { return [row] }
            let notes = section.notes.map { SidebarRow.note(NoteKey(repoID: repoID, noteID: $0.id), title: $0.title) }
            return [row] + notes
        }
    }

    /// The Board sidebar: each repo's row with its open cards, then while expanded one row per column that
    /// has a card, in the order To-do, Working, To be merged, Failed, Done. A column with no card has no row, and a
    /// repo with no card in any column has no child rows. A repo absent from `counts` reads as `RepoCount.empty`.
    public static func board(repos: [Repo], counts: [String: RepoCount], collapsed: Set<String>) -> [SidebarRow] {
        repos.flatMap { repo -> [SidebarRow] in
            let count = counts[repo.id] ?? .empty
            let isExpanded = !collapsed.contains(repo.id)
            let columns: [(status: BkfStatus, count: Int, needsAttention: Bool)] = [
                (.todo, count.todo, false),
                (.working, count.working, false),
                (.review, count.review, count.needsReview),
                (.failed, count.failed, false),
                (.done, count.done, false),
            ]
            let children = columns.filter { $0.count > 0 }.map { column in
                SidebarRow.column(repoID: repo.id, status: column.status, count: column.count,
                                  needsAttention: column.needsAttention)
            }
            let hasChildren = !children.isEmpty
            let row = SidebarRow.repo(RepoRow(repoID: repo.id, name: repo.name, count: count.open,
                                              needsAttention: count.needsReview, isExpanded: isExpanded,
                                              hasChildren: hasChildren, canToggle: hasChildren))
            guard isExpanded else { return [row] }
            return [row] + children
        }
    }
}
