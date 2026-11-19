import Foundation

/// Finds the tmux binary. A GUI app does not inherit the shell's PATH, so the usual install
/// locations are listed explicitly.
public enum TmuxLocator {
    public static let candidates = ["/opt/homebrew/bin/tmux", "/usr/local/bin/tmux", "/usr/bin/tmux"]

    /// The first candidate that is an executable file, or nil when none is.
    public static func find(candidates: [String] = candidates) -> URL? {
        ExecutableFile.first(in: candidates)
    }

    /// True when the path can be run. Same rule as `ExecutableFile.isRunnable`.
    public static func isRunnableFile(_ url: URL) -> Bool {
        ExecutableFile.isRunnable(url)
    }
}
