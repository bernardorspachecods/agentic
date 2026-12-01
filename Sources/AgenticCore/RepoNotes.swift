import Foundation

public struct NoteKey: Hashable, Sendable {
    public let repoID: String
    public let noteID: String

    public init(repoID: String, noteID: String) {
        self.repoID = repoID
        self.noteID = noteID
    }

    public var documentID: String {
        repoID + "/" + noteID
    }
}

public struct RepoSection: Equatable, Identifiable, Sendable {
    public let repo: Repo
    public let notes: [NoteSummary]

    public init(repo: Repo, notes: [NoteSummary]) {
        self.repo = repo
        self.notes = notes
    }

    public var id: String { repo.id }
}

public struct RepoNotesLibrary: Sendable {
    public let repos: [Repo]

    public init(repos: [Repo]) {
        self.repos = repos
    }

    public var availableRepos: [Repo] {
        repos.filter(\.isAvailable)
    }

    public func folder(for repoID: String) throws -> NotesFolder {
        guard let repo = repos.first(where: { $0.id == repoID }) else { throw NotesError.unknownRepo(repoID) }
        guard repo.isAvailable else { throw NotesError.missingRoot(repo.path) }
        return Self.folder(of: repo)
    }

    public func sections(matching query: String) -> [RepoSection] {
        let showEmpty = NoteRules.isBlank(query)
        return availableRepos.compactMap { repo in
            guard let notes = try? Self.folder(of: repo).search(query), showEmpty || !notes.isEmpty else { return nil }
            return RepoSection(repo: repo, notes: notes)
        }
    }

    public func stamps() -> [NoteKey: Date] {
        var result: [NoteKey: Date] = [:]
        for repo in availableRepos {
            guard let stamps = try? Self.folder(of: repo).stamps() else { continue }
            for (noteID, date) in stamps {
                result[NoteKey(repoID: repo.id, noteID: noteID)] = date
            }
        }
        return result
    }

    public func repoIDForNewNote(selection: NoteKey?) -> String? {
        let available = availableRepos
        if let selection, available.contains(where: { $0.id == selection.repoID }) {
            return selection.repoID
        }
        return available.count == 1 ? available[0].id : nil
    }

    private static func folder(of repo: Repo) -> NotesFolder {
        NotesFolder(root: URL(fileURLWithPath: repo.path, isDirectory: true), scheme: .repoNotes)
    }
}
