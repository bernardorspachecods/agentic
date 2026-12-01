import Foundation

public enum BacklogReader {
    public static let relativePaths = ["backlog.md", "plans/backlog.md"]

    public static func entries(repoRoot: URL) -> [BacklogEntry] {
        relativePaths.flatMap { path -> [BacklogEntry] in
            guard let text = regularFileText(repoRoot.appendingPathComponent(path)) else { return [] }
            return BacklogParser.entries(markdown: text, file: path)
        }
    }

    private static func regularFileText(_ url: URL) -> String? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              attributes[.type] as? FileAttributeType == .typeRegular else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }
}
