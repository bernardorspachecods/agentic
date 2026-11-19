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

    /// The tmux session name: `agentic-` + slug of `name` + `-` + the first 6 characters of `id`.
    /// tmux forbids `.` and `:`, so the result has only `a-z`, `0-9` and `-`, and at most 48 characters.
    public var sessionName: String {
        let idPart = Self.idPrefix(id)
        let prefix = "agentic-"
        let suffix = idPart.isEmpty ? "" : "-" + idPart
        let room = Self.maxSessionNameLength - prefix.count - suffix.count
        return prefix + Self.slug(name, maxLength: room) + suffix
    }

    static let maxSessionNameLength = 48

    /// The first 6 characters of the id, lowercased, letters and digits only. `RepoStore` gives
    /// every repo a prefix no other repo has, so same-name repos get different session names.
    static func idPrefix(_ id: String) -> String {
        String(id.lowercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) }.prefix(6))
    }

    /// Lowercase `a-z 0-9`, every other run as one `-`, no leading or trailing `-`, at most
    /// `maxLength` characters, and `fallback` when nothing is left.
    static func slug(_ name: String, maxLength: Int, fallback: String = "repo") -> String {
        let allowed = Set("abcdefghijklmnopqrstuvwxyz0123456789")
        var result = ""
        var inRun = false
        for character in NoteRules.fold(name) {
            if allowed.contains(character) {
                result.append(character)
                inRun = false
            } else if !inRun {
                result.append("-")
                inRun = true
            }
        }
        let bounded = trimDashes(trimDashes(result).prefix(maxLength))
        return bounded.isEmpty ? fallback : bounded
    }

    /// The one way to compare or store a directory's location: standardized, symbolic links
    /// resolved, no trailing `/`. Two paths name the same directory exactly when these match.
    static func canonicalPath(_ path: String) -> String {
        var resolved = URL(fileURLWithPath: path).standardizedFileURL.resolvingSymlinksInPath().path
        while resolved.count > 1 && resolved.hasSuffix("/") {
            resolved.removeLast()
        }
        return resolved
    }

    private static func trimDashes<S: StringProtocol>(_ text: S) -> String {
        String(text).trimmingCharacters(in: CharacterSet(charactersIn: "-"))
    }
}
