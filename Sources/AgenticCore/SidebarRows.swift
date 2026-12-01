import Foundation

public enum SidebarRowID: Hashable, Sendable {
    case repo(String)
    case note(NoteKey)
    case column(repoID: String, kind: BoardColumnKind)
}

public struct RepoRow: Equatable, Sendable {
    public let repoID: String
    public let name: String
    public let count: Int
    public let isExpanded: Bool
    public let hasChildren: Bool
    public let canToggle: Bool

    public init(repoID: String, name: String, count: Int, isExpanded: Bool, hasChildren: Bool, canToggle: Bool) {
        self.repoID = repoID
        self.name = name
        self.count = count
        self.isExpanded = isExpanded
        self.hasChildren = hasChildren
        self.canToggle = canToggle
    }
}

public enum SidebarRow: Equatable, Identifiable, Sendable {
    case repo(RepoRow)
    case note(NoteKey, title: String)
    case column(repoID: String, kind: BoardColumnKind, count: Int)

    public var id: SidebarRowID {
        switch self {
        case .repo(let row): return .repo(row.repoID)
        case .note(let key, _): return .note(key)
        case .column(let repoID, let kind, _): return .column(repoID: repoID, kind: kind)
        }
    }
}

public enum SidebarRows {
    public static func notes(sections: [RepoSection], collapsed: Set<String>, searching: Bool) -> [SidebarRow] {
        sections.flatMap { section -> [SidebarRow] in
            let repoID = section.repo.id
            let hasChildren = !section.notes.isEmpty
            let isExpanded = searching || !collapsed.contains(repoID)
            let row = SidebarRow.repo(RepoRow(repoID: repoID, name: section.repo.name, count: section.notes.count,
                                              isExpanded: isExpanded, hasChildren: hasChildren,
                                              canToggle: hasChildren && !searching))
            guard isExpanded else { return [row] }
            let notes = section.notes.map { SidebarRow.note(NoteKey(repoID: repoID, noteID: $0.id), title: $0.title) }
            return [row] + notes
        }
    }

    public static func board(repos: [Repo], counts: [String: RepoCount], collapsed: Set<String>) -> [SidebarRow] {
        repos.flatMap { repo -> [SidebarRow] in
            let count = counts[repo.id] ?? .empty
            let isExpanded = !collapsed.contains(repo.id)
            let children = BoardColumnKind.allCases.compactMap { kind -> SidebarRow? in
                let total = count.count(in: kind)
                guard total > 0 else { return nil }
                return .column(repoID: repo.id, kind: kind, count: total)
            }
            let hasChildren = !children.isEmpty
            let row = SidebarRow.repo(RepoRow(repoID: repo.id, name: repo.name, count: count.open,
                                              isExpanded: isExpanded, hasChildren: hasChildren,
                                              canToggle: hasChildren))
            guard isExpanded else { return [row] }
            return [row] + children
        }
    }
}
