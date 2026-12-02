import AgenticCore
import Foundation

extension BoardModel {
    nonisolated static func read(repos: [Repo]) -> BoardReading {
        var backlog: [String: [BacklogEntry]] = [:]
        for repo in repos {
            backlog[Repo.canonicalPath(repo.path)] = BacklogReader.entries(repoRoot: URL(fileURLWithPath: repo.path, isDirectory: true))
        }
        return BoardReading(backlog: backlog)
    }
}

struct BoardReading: Sendable {
    let backlog: [String: [BacklogEntry]]
}
