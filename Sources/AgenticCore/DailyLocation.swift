import Foundation

/// Where the Daily file lives: `daily.md` at the root of the agentic repository in the app's list.
public enum DailyLocation {
    /// The file name at the repository root.
    public static let fileName = "daily.md"

    /// The source of a to-do made from a selection in Daily; a note's is `notes:<id>.md`.
    public static let source = "daily"

    /// The first repo, in list order, whose folder is named `agentic` (compared ignoring case).
    /// Nil when no repo in the list is one.
    public static func agenticRepo(in repos: [Repo]) -> Repo? {
        repos.first { repo in
            URL(fileURLWithPath: repo.path).lastPathComponent.lowercased() == "agentic"
        }
    }

    /// The Daily file's URL inside `repo`. It does not check that the file exists.
    public static func fileURL(for repo: Repo) -> URL {
        URL(fileURLWithPath: repo.path, isDirectory: true).appendingPathComponent(fileName)
    }
}
