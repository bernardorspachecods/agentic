import Foundation

public enum AddRepoTarget: Equatable, Sendable {
    case listed(String)
    case folder(String)

    public var listedRepoID: String? {
        if case .listed(let id) = self { return id }
        return nil
    }

    public func isAllowed(for choice: AddTaskChoice) -> Bool {
        switch self {
        case .listed: true
        case .folder: choice.allowsFolderOutsideList
        }
    }
}

public struct AddRepoSelection: Equatable, Sendable {
    public private(set) var repoID: String?
    public private(set) var otherFolder: String?

    public init(repoID: String?) {
        self.repoID = repoID
    }

    public var otherFolderName: String? {
        otherFolder.map { URL(fileURLWithPath: $0).lastPathComponent }
    }

    public mutating func select(repoID: String) {
        self.repoID = repoID
        otherFolder = nil
    }

    public mutating func pick(folder: String, available: [Repo]) {
        let canonical = Repo.canonicalPath(folder)
        if let repo = available.first(where: { Repo.canonicalPath($0.path) == canonical }) {
            select(repoID: repo.id)
        } else {
            otherFolder = canonical
        }
    }

    public func target(for choice: AddTaskChoice) -> AddRepoTarget? {
        if choice.allowsFolderOutsideList, let otherFolder { return .folder(otherFolder) }
        return repoID.map { .listed($0) }
    }
}
