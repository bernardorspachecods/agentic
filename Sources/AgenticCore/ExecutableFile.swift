import Foundation

public enum ExecutableFile {
    public static func isRunnable(_ url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
            && !isDirectory.boolValue
            && FileManager.default.isExecutableFile(atPath: url.path)
    }

    static func installCandidates(_ name: String, home: String) -> [String] {
        ["\(home)/.local/bin/\(name)", "/opt/homebrew/bin/\(name)", "/usr/local/bin/\(name)"]
    }

    public static func first(in candidates: [String]) -> URL? {
        candidates
            .map { URL(fileURLWithPath: $0) }
            .first { isRunnable($0) }
    }
}
