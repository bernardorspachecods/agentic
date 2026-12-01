import Foundation

public enum DailyLocation {
    public static let fileName = "daily.md"

    public static let source = "daily"

    public static func agenticRepo(in repos: [Repo]) -> Repo? {
        repos.first { repo in
            URL(fileURLWithPath: repo.path).lastPathComponent.lowercased() == "agentic"
        }
    }

    public static func fileURL(for repo: Repo) -> URL {
        URL(fileURLWithPath: repo.path, isDirectory: true).appendingPathComponent(fileName)
    }
}
