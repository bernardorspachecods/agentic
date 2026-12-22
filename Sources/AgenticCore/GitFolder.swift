import Foundation

public enum GitFolder {
    public static func isInRepository(_ path: String) -> Bool {
        var folder = URL(fileURLWithPath: path).standardizedFileURL
        while !FileManager.default.fileExists(atPath: folder.appendingPathComponent(".git").path) {
            guard folder.path != "/" else { return false }
            folder.deleteLastPathComponent()
        }
        return true
    }
}
