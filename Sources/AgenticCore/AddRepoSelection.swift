import Foundation

/// Where a to-do of the "New To-do" form is created: in a repo of the Settings list, or in a folder picked through
/// Other… for Task, which is not in the list.
public enum AddRepoTarget: Equatable, Sendable {
    /// A repo of the Settings list, by its id.
    case listed(String)
    /// A folder outside the list, by its canonical path (`Repo.canonicalPath`).
    case folder(String)

    /// The listed repo the creation remembers as the form's repo. Nil for a folder outside the list: a start there
    /// leaves the remembered repo as it was.
    public var listedRepoID: String? {
        if case .listed(let id) = self { return id }
        return nil
    }

    /// Whether a choice may create in this target. A folder outside the list is used by Task and Claude only.
    public func isAllowed(for choice: AddTaskChoice) -> Bool {
        switch self {
        case .listed: true
        case .folder: choice.allowsFolderOutsideList
        }
    }
}

/// The repository of the "New To-do" form. It keeps the listed repo the owner chose last, and the folder picked through
/// Other…, which only Task and Claude use: Add and Note keep using the listed repo. Choosing a listed repo, under any choice,
/// discards the folder, and picking a folder replaces it.
public struct AddRepoSelection: Equatable, Sendable {
    /// The listed repo the owner chose last. It is kept while a folder outside the list is in use.
    public private(set) var repoID: String?
    /// The canonical path of the folder picked through Other…; nil when none is in use.
    public private(set) var otherFolder: String?

    public init(repoID: String?) {
        self.repoID = repoID
    }

    /// The last path component of the folder outside the list, which the form's control shows; nil when none is in use.
    public var otherFolderName: String? {
        otherFolder.map { URL(fileURLWithPath: $0).lastPathComponent }
    }

    /// Chooses a listed repo: it becomes the repo and the folder outside the list is discarded.
    public mutating func select(repoID: String) {
        self.repoID = repoID
        otherFolder = nil
    }

    /// Takes a folder picked through Other…. A folder that is the same directory as an available listed repo selects
    /// that repo, exactly as choosing it does; any other folder becomes the folder outside the list, in place of the
    /// one before. `available` is the list's repos whose folder exists.
    public mutating func pick(folder: String, available: [Repo]) {
        let canonical = Repo.canonicalPath(folder)
        if let repo = available.first(where: { Repo.canonicalPath($0.path) == canonical }) {
            select(repoID: repo.id)
        } else {
            otherFolder = canonical
        }
    }

    /// The target a choice creates in: the folder outside the list under Task and Claude while one is in use, else
    /// the listed repo. Nil when no repo is chosen.
    public func target(for choice: AddTaskChoice) -> AddRepoTarget? {
        if choice.allowsFolderOutsideList, let otherFolder { return .folder(otherFolder) }
        return repoID.map { .listed($0) }
    }
}
