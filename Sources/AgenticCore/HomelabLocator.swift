import Foundation

public enum HomelabLocator {
    public static func candidates(home: String = NSHomeDirectory()) -> [String] {
        ExecutableFile.installCandidates("homelab", home: home)
    }

    public static func find(candidates: [String] = candidates()) -> URL? {
        ExecutableFile.first(in: candidates)
    }
}
