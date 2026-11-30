import Foundation

/// Finds the `bkf` command.
public enum BkfLocator {
    /// The candidate paths in the order they are tried. `home` is the user's home folder.
    public static func candidates(home: String = NSHomeDirectory()) -> [String] {
        ExecutableFile.installCandidates("bkf", home: home)
    }

    /// The first candidate that is an executable file, or nil when none is.
    public static func find(candidates: [String] = candidates()) -> URL? {
        ExecutableFile.first(in: candidates)
    }
}
