import Foundation

public struct NoteKey: Hashable, Sendable {
    public let repoID: String
    public let noteID: String

    public init(repoID: String, noteID: String) {
        self.repoID = repoID
        self.noteID = noteID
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

    public func sections() -> [RepoSection] {
        availableRepos.compactMap { repo in
            guard let notes = try? Self.folder(of: repo).list() else { return nil }
            return RepoSection(repo: repo, notes: notes)
        }
    }

    public func noteFiles(in sections: [RepoSection]) -> [NoteKey: URL] {
        var result: [NoteKey: URL] = [:]
        for section in sections {
            let folder = Self.folder(of: section.repo)
            for note in section.notes {
                let file = SidePanelFiles.canonical(folder.fileURL(for: note.id))
                result[NoteKey(repoID: section.repo.id, noteID: note.id)] = file
            }
        }
        return result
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

    private static func folder(of repo: Repo) -> NotesFolder {
        NotesFolder(root: URL(fileURLWithPath: repo.path, isDirectory: true), scheme: .repoNotes)
    }
}
