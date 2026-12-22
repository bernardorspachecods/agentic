import Foundation

public enum SidePanelFiles {
    public static func canonical(_ url: URL) -> URL {
        url.resolvingSymlinksInPath().standardizedFileURL
    }

    public static func list(daily: URL?, added: [URL]) -> [URL] {
        var seen = Set<String>()
        var listed = [URL]()
        for url in ([daily].compactMap { $0 } + added) {
            let path = canonical(url)
            guard seen.insert(path.path).inserted else { continue }
            listed.append(path)
        }
        return listed
    }

    public static func all(files: [URL], sections: [RepoSection], noteFiles: [NoteKey: URL]) -> [URL] {
        files + sections.flatMap { section in
            section.notes.compactMap { noteFiles[NoteKey(repoID: section.repo.id, noteID: $0.id)] }
        }
    }

    public static func selected(stored: URL?, listed: [URL]) -> URL? {
        if let stored {
            let path = canonical(stored)
            if let match = listed.first(where: { $0.path == path.path }) { return match }
        }
        return listed.first
    }

    public static func menuTitles(for urls: [URL]) -> [String] {
        let names = urls.map(\.lastPathComponent)
        return urls.indices.map { index in
            guard names.filter({ $0 == names[index] }).count > 1 else { return names[index] }
            let parent = urls[index].deletingLastPathComponent().lastPathComponent
            return "\(parent)/\(names[index])"
        }
    }

    public static func containingRepo(for file: URL, in repos: [Repo]) -> Repo? {
        let path = canonical(file).path
        func root(_ repo: Repo) -> String { canonical(URL(fileURLWithPath: repo.path, isDirectory: true)).path }
        return repos.filter { path.hasPrefix(root($0) + "/") }.max { root($0).count < root($1).count }
    }

    public static func newNoteRepoID(selected: URL?, repos: [Repo]) -> String? {
        let available = repos.filter(\.isAvailable)
        if let selected, let repo = containingRepo(for: selected, in: available) {
            return repo.id
        }
        if let agentic = DailyLocation.agenticRepo(in: available) {
            return agentic.id
        }
        return available.first?.id
    }

    public static func repoRoot(for file: URL, in repos: [Repo]) -> Repo? {
        let folder = canonical(file).deletingLastPathComponent().path
        return repos.first { canonical(URL(fileURLWithPath: $0.path, isDirectory: true)).path == folder }
    }

    public static func isRepoNote(_ file: URL, in repos: [Repo]) -> Bool {
        let path = canonical(file)
        guard path.pathExtension == NoteRules.noteExtension,
              let repo = repoRoot(for: path, in: repos), repo.isAvailable else { return false }
        return NoteScheme.repoNotes.accepts(path.deletingPathExtension().lastPathComponent)
    }
}
