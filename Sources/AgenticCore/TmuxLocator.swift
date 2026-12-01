import Foundation

public enum TmuxLocator {
    public static let candidates = ["/opt/homebrew/bin/tmux", "/usr/local/bin/tmux", "/usr/bin/tmux"]

    public static func find(candidates: [String] = candidates) -> URL? {
        ExecutableFile.first(in: candidates)
    }

    public static func isRunnableFile(_ url: URL) -> Bool {
        ExecutableFile.isRunnable(url)
    }
}
