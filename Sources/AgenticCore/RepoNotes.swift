import Foundation

/// Identifies one note across repositories: the repo and the note's name inside it.
public struct NoteKey: Hashable, Sendable {
    public let repoID: String
    /// The file name without `.md`.
    public let noteID: String

    public init(repoID: String, noteID: String) {
        self.repoID = repoID
        self.noteID = noteID
    }

    /// One string that is unique across repos, for views that need a plain identifier.
    public var documentID: String {
        repoID + "/" + noteID
    }
}

/// One repository's notes as the sidebar shows them.
public struct RepoSection: Equatable, Identifiable, Sendable {
    public let repo: Repo
    /// Newest first.
    public let notes: [NoteSummary]

    public init(repo: Repo, notes: [NoteSummary]) {
        self.repo = repo
        self.notes = notes
    }

    public var id: String { repo.id }
}

/// The notes of every repository in the list: each repo's root is a `NotesFolder` with the
/// `.repoNotes` scheme. Nothing is cached; every call reads the disk. A repo whose folder is gone
/// or cannot be read is left out of listings, so one broken repo never hides the others.
public struct RepoNotesLibrary: Sendable {
    public let repos: [Repo]

    public init(repos: [Repo]) {
        self.repos = repos
    }

    /// The repos whose folder exists now, in list order.
    public var availableRepos: [Repo] {
        repos.filter(\.isAvailable)
    }

    /// The folder of a repo's notes. Throws `unknownRepo` for an id no repo has and `missingRoot`
    /// when the repo's folder is gone.
    public func folder(for repoID: String) throws -> NotesFolder {
        guard let repo = repos.first(where: { $0.id == repoID }) else { throw NotesError.unknownRepo(repoID) }
        guard repo.isAvailable else { throw NotesError.missingRoot(repo.path) }
        return Self.folder(of: repo)
    }

    /// One section per available repo, in list order. With a blank query every available repo has a
    /// section, even one with no notes. With any other query only a repo with a note matching it does.
    public func sections(matching query: String) -> [RepoSection] {
        let showEmpty = NoteRules.isBlank(query)
        return availableRepos.compactMap { repo in
            guard let notes = try? Self.folder(of: repo).search(query), showEmpty || !notes.isEmpty else { return nil }
            return RepoSection(repo: repo, notes: notes)
        }
    }

    /// The modification date of every note of every available repo. Reads no note content, so it
    /// can be polled cheaply to see whether anything changed.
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

    /// The repo a new note goes to when the caller names none: the selection's repo while it is
    /// available, else the only available repo, else nil.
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
