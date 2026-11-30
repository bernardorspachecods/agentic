import Foundation

/// Finds the `homelab` command, where `BkfLocator` finds `bkf`.
public enum HomelabLocator {
    public static func candidates(home: String = NSHomeDirectory()) -> [String] {
        ExecutableFile.installCandidates("homelab", home: home)
    }

    /// The first candidate that is an executable file, or nil when none is.
    public static func find(candidates: [String] = candidates()) -> URL? {
        ExecutableFile.first(in: candidates)
    }
}
