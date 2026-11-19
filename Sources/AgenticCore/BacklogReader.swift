import Foundation

/// The backlog entries of one repo, read from its root. Read only.
public enum BacklogReader {
    /// The backlog files Agentic reads, relative to the repo root, in the order their entries are listed.
    public static let relativePaths = ["backlog.md", "plans/backlog.md"]

    /// The entries of each backlog file that exists as a regular file and reads as UTF-8. A missing,
    /// unreadable, linked or folder path contributes nothing; no error is thrown.
    public static func entries(repoRoot: URL) -> [BacklogEntry] {
        relativePaths.flatMap { path -> [BacklogEntry] in
            guard let text = regularFileText(repoRoot.appendingPathComponent(path)) else { return [] }
            return BacklogParser.entries(markdown: text, file: path)
        }
    }

    /// The text of the file, or nil. `attributesOfItem` describes a symbolic link as a link, not as its target.
    private static func regularFileText(_ url: URL) -> String? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              attributes[.type] as? FileAttributeType == .typeRegular else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }
}
