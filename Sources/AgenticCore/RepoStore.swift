import Foundation

/// The list of repos, kept in one human-readable JSON file. The file is the only state; nothing
/// is cached. Writes are atomic. A corrupt file is never overwritten. Nothing here touches a
/// repo's own directory.
public struct RepoStore: Sendable {
    /// `<channel folder>/repos.json` under the user's Application Support directory: `Agentic/repos.json`,
    /// or the agent test copy's own folder (`BuildChannel.supportFolderName`).
    public static func defaultURL(for channel: BuildChannel) -> URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Application Support", isDirectory: true)
        return support.appendingPathComponent("\(channel.supportFolderName)/repos.json")
    }

    public let file: URL

    public init(file: URL) {
        self.file = file
    }

    /// The repos in alphabetical order (`Repo.sorted`), whatever order the file has. A missing file is
    /// an empty list; an undecodable file throws `corruptFile` and is not changed.
    public func list() throws -> [Repo] {
        guard FileManager.default.fileExists(atPath: file.path) else { return [] }
        let data = try Data(contentsOf: file)
        do {
            return Repo.sorted(try JSONDecoder().decode([Repo].self, from: data))
        } catch {
            throw RepoError.corruptFile(file)
        }
    }

    /// Adds the directory at `path` (it must exist) and returns the new repo. The name defaults to
    /// the directory's last path component. Throws `duplicate` when a repo already has this directory.
    @discardableResult
    public func add(path: String, name: String? = nil) throws -> Repo {
        var repos = try list()
        let resolved = Repo.canonicalPath(path)
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: resolved, isDirectory: &isDirectory) else {
            throw RepoError.pathNotFound(path)
        }
        guard isDirectory.boolValue else { throw RepoError.notADirectory(path) }
        guard !repos.contains(where: { Repo.canonicalPath($0.path) == resolved }) else {
            throw RepoError.duplicate(path)
        }
        let chosen = try Self.cleanName(name ?? URL(fileURLWithPath: resolved).lastPathComponent)
        let repo = Repo(id: Self.freshID(avoiding: repos), name: chosen, path: resolved)
        repos.append(repo)
        try save(repos)
        return repo
    }

    /// Renames the repo and returns it. Throws `unknownRepo` or `blankName`; nothing changes then.
    @discardableResult
    public func rename(id: String, to name: String) throws -> Repo {
        var repos = try list()
        let index = try Self.index(of: id, in: repos)
        repos[index].name = try Self.cleanName(name)
        try save(repos)
        return repos[index]
    }

    /// Removes the repo from the list only. The directory and its files are never touched.
    public func remove(id: String) throws {
        var repos = try list()
        let index = try Self.index(of: id, in: repos)
        repos.remove(at: index)
        try save(repos)
    }

    // MARK: - Private

    /// Writes the whole list atomically, creating the parent directory on the first write.
    private func save(_ repos: [Repo]) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true
        )
        try encoder.encode(repos).write(to: file, options: .atomic)
    }

    /// The trimmed name, or `blankName` when nothing is left. The one name rule.
    private static func cleanName(_ raw: String) throws -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw RepoError.blankName }
        return trimmed
    }

    private static func index(of id: String, in repos: [Repo]) throws -> Int {
        guard let index = repos.firstIndex(where: { $0.id == id }) else { throw RepoError.unknownRepo(id) }
        return index
    }

    /// A new UUID whose session-name prefix no existing repo uses.
    private static func freshID(avoiding repos: [Repo]) -> String {
        let taken = Set(repos.map { Repo.idPrefix($0.id) })
        var id = UUID().uuidString
        while taken.contains(Repo.idPrefix(id)) {
            id = UUID().uuidString
        }
        return id
    }
}
