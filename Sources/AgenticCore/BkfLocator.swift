import Foundation

/// Finds the `bkf` command. A GUI app does not inherit the shell's PATH, so the usual install
/// locations are listed explicitly, the user's own folder first.
public enum BkfLocator {
    /// The candidate paths in the order they are tried. `home` is the user's home folder.
    public static func candidates(home: String = NSHomeDirectory()) -> [String] {
        ["\(home)/.local/bin/bkf", "/opt/homebrew/bin/bkf", "/usr/local/bin/bkf"]
    }

    /// The first candidate that is an executable file, or nil when none is.
    public static func find(candidates: [String] = candidates()) -> URL? {
        ExecutableFile.first(in: candidates)
    }
}
