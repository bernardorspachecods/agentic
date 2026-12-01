import Foundation

public struct Repo: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public var name: String
    public var path: String

    public init(id: String, name: String, path: String) {
        self.id = id
        self.name = name
        self.path = path
    }

    public var isAvailable: Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) && isDirectory.boolValue
    }

    public static func sorted(_ repos: [Repo]) -> [Repo] {
        repos.sorted { first, second in
            let byName = first.name.localizedStandardCompare(second.name)
            if byName != .orderedSame { return byName == .orderedAscending }
            if first.path != second.path { return first.path < second.path }
            return first.id < second.id
        }
    }

    static func idPrefix(_ id: String) -> String {
        String(id.lowercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) }.prefix(6))
    }

    public static func canonicalPath(_ path: String) -> String {
        var resolved = URL(fileURLWithPath: path).standardizedFileURL.resolvingSymlinksInPath().path
        while resolved.count > 1 && resolved.hasSuffix("/") {
            resolved.removeLast()
        }
        return resolved
    }
}
