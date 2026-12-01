import Foundation

public enum BkfLocator {
    public static func candidates(home: String = NSHomeDirectory()) -> [String] {
        ExecutableFile.installCandidates("bkf", home: home)
    }

    public static func find(candidates: [String] = candidates()) -> URL? {
        ExecutableFile.first(in: candidates)
    }
}
