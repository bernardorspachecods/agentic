import Foundation

extension WindowGrid {
    public static func arrangesNewWindows(
        _ newIDs: Set<Int>, among windows: [WindowFrame], always: Bool, repoFolders: [String]
    ) -> Bool {
        guard !newIDs.isEmpty else { return false }
        if always { return true }
        let openRepos = Set(windows.filter { !newIDs.contains($0.windowID) }
            .compactMap { RepoFolder.key(for: $0.path, folders: repoFolders) })
        return windows.contains { newIDs.contains($0.windowID)
            && RepoFolder.key(for: $0.path, folders: repoFolders).map(openRepos.contains) == true }
    }
}
