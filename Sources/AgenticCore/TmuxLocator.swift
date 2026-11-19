import Foundation

/// Finds the tmux binary. A GUI app does not inherit the shell's PATH, so the usual install
/// locations are listed explicitly.
public enum TmuxLocator {
    public static let candidates = ["/opt/homebrew/bin/tmux", "/usr/local/bin/tmux", "/usr/bin/tmux"]

    /// The first candidate that is an executable file, or nil when none is.
    public static func find(candidates: [String] = candidates) -> URL? {
        candidates
            .map { URL(fileURLWithPath: $0) }
            .first { isRunnableFile($0) }
    }

    /// True when the path is an existing, executable file (not a directory). The one check that
    /// decides whether a tmux path can be run.
    public static func isRunnableFile(_ url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
            && !isDirectory.boolValue
            && FileManager.default.isExecutableFile(atPath: url.path)
    }
}
