import Foundation

/// The identity of a sidebar row, unique within its list: a repo row is its repo id, a note row its
/// `NoteKey`, a board column row its repo id and column.
public enum SidebarRowID: Hashable, Sendable {
    case repo(String)
    case note(NoteKey)
    case column(repoID: String, status: TaskStatus)
}

/// A repo's row: its name, the number at its trailing side, and whether its child rows are listed.
public struct RepoRow: Equatable, Sendable {
    public let repoID: String
    public let name: String
    public let count: Int
    public let needsAttention: Bool
    /// True while the child rows follow this row.
    public let isExpanded: Bool
    /// False while the expansion cannot change, which is while a search forces every repo open.
    public let canToggle: Bool

    public init(repoID: String, name: String, count: Int, needsAttention: Bool, isExpanded: Bool, canToggle: Bool) {
        self.repoID = repoID
        self.name = name
        self.count = count
        self.needsAttention = needsAttention
        self.isExpanded = isExpanded
        self.canToggle = canToggle
    }
}

/// One row of a sidebar. Both sidebars are one flat list of these, in order; a child row follows its
/// repo row only while that repo is expanded.
public enum SidebarRow: Equatable, Identifiable, Sendable {
    case repo(RepoRow)
    case note(NoteKey, title: String)
    case column(repoID: String, status: TaskStatus, count: Int, needsAttention: Bool)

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
    /// expanded. While `searching`, every repo is expanded and cannot be collapsed.
    public static func notes(sections: [RepoSection], collapsed: Set<String>, searching: Bool) -> [SidebarRow] {
        sections.flatMap { section -> [SidebarRow] in
            let repoID = section.repo.id
            let isExpanded = searching || !collapsed.contains(repoID)
            let row = SidebarRow.repo(RepoRow(repoID: repoID, name: section.repo.name, count: section.notes.count,
                                              needsAttention: false, isExpanded: isExpanded, canToggle: !searching))
            guard isExpanded else { return [row] }
            let notes = section.notes.map { SidebarRow.note(NoteKey(repoID: repoID, noteID: $0.id), title: $0.title) }
            return [row] + notes
        }
    }

    /// The Board sidebar: each repo's row with its open cards, then its three columns while expanded.
    /// A repo with no card has zero counts; a repo absent from `counts` reads as `RepoCount.empty`.
    public static func board(repos: [Repo], counts: [String: RepoCount], collapsed: Set<String>) -> [SidebarRow] {
        repos.flatMap { repo -> [SidebarRow] in
            let count = counts[repo.id] ?? .empty
            let isExpanded = !collapsed.contains(repo.id)
            let row = SidebarRow.repo(RepoRow(repoID: repo.id, name: repo.name, count: count.open,
                                              needsAttention: count.needsReview, isExpanded: isExpanded, canToggle: true))
            guard isExpanded else { return [row] }
            return [
                row,
                .column(repoID: repo.id, status: .todo, count: count.todo, needsAttention: false),
                .column(repoID: repo.id, status: .working, count: count.working, needsAttention: false),
                .column(repoID: repo.id, status: .review, count: count.review, needsAttention: count.needsReview),
            ]
        }
    }
}
