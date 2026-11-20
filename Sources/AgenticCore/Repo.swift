import Foundation

/// A code repository in the app's list. A value type; the list itself lives in `RepoStore`.
public struct Repo: Codable, Equatable, Identifiable, Sendable {
    /// Assigned by `RepoStore.add` and never changed.
    public let id: String
    /// Display name, trimmed and never blank.
    public var name: String
    /// Absolute path of the directory: standardized, symbolic links resolved.
    public var path: String

    public init(id: String, name: String, path: String) {
        self.id = id
        self.name = name
        self.path = path
    }

    /// True while `path` exists and is a directory. Checked at call time, never stored.
    public var isAvailable: Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) && isDirectory.boolValue
    }

    /// The one order of repos, used by the Settings list, the menu bar panel and the notes sidebar:
    /// by name, ignoring case and accents and reading digit runs as numbers ("repo2" before
    /// "repo10"); repos with the same name by path, then by id, so the order is always the same.
    public static func sorted(_ repos: [Repo]) -> [Repo] {
        repos.sorted { first, second in
            let byName = first.name.localizedStandardCompare(second.name)
            if byName != .orderedSame { return byName == .orderedAscending }
            if first.path != second.path { return first.path < second.path }
            return first.id < second.id
        }
    }

    /// The first 6 characters of the id, lowercased, letters and digits only. `RepoStore` gives
    /// every repo a prefix no other repo has.
    static func idPrefix(_ id: String) -> String {
        String(id.lowercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) }.prefix(6))
    }

    /// The one way to compare or store a directory's location: standardized, symbolic links
    /// resolved, no trailing `/`. Two paths name the same directory exactly when these match.
    public static func canonicalPath(_ path: String) -> String {
        var resolved = URL(fileURLWithPath: path).standardizedFileURL.resolvingSymlinksInPath().path
        while resolved.count > 1 && resolved.hasSuffix("/") {
            resolved.removeLast()
        }
        return resolved
    }
}
