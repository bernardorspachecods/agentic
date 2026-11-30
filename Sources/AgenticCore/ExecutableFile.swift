import Foundation

/// The one definition of a path that can be run: an existing executable file, not a directory.
/// Used by every locator, so a GUI app finds its helpers the same way everywhere.
public enum ExecutableFile {
    /// True when the path is an existing, executable file (not a directory).
    public static func isRunnable(_ url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
            && !isDirectory.boolValue
            && FileManager.default.isExecutableFile(atPath: url.path)
    }

    /// Where a command of the user's is installed, the user's own folder first. A GUI app does not inherit the
    /// shell's PATH, so the locations are listed explicitly.
    static func installCandidates(_ name: String, home: String) -> [String] {
        ["\(home)/.local/bin/\(name)", "/opt/homebrew/bin/\(name)", "/usr/local/bin/\(name)"]
    }

    /// The first candidate path that is runnable, or nil when none is.
    public static func first(in candidates: [String]) -> URL? {
        candidates
            .map { URL(fileURLWithPath: $0) }
            .first { isRunnable($0) }
    }
}
