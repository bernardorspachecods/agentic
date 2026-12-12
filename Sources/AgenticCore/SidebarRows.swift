import Foundation

public enum SidebarRowID: Hashable, Sendable {
    case repo(String)
    case note(NoteKey)
    case todo(repoID: String)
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
    case todo(repoID: String, count: Int)

    public var id: SidebarRowID {
        switch self {
        case .repo(let row): return .repo(row.repoID)
        case .note(let key, _): return .note(key)
        case .todo(let repoID, _): return .todo(repoID: repoID)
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

    public static func board(repos: [Repo], counts: [String: Int], collapsed: Set<String>) -> [SidebarRow] {
        repos.flatMap { repo -> [SidebarRow] in
            let count = counts[repo.id] ?? 0
            let isExpanded = !collapsed.contains(repo.id)
            let row = SidebarRow.repo(RepoRow(repoID: repo.id, name: repo.name, count: count,
                                              isExpanded: isExpanded, hasChildren: count > 0,
                                              canToggle: count > 0))
            guard isExpanded, count > 0 else { return [row] }
            return [row, .todo(repoID: repo.id, count: count)]
        }
    }
}
