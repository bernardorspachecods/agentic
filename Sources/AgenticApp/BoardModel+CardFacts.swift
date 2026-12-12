import AgenticCore
import Foundation

extension BoardModel {
    func facts(_ item: BoardItem, showRepoName: Bool, repos: [Repo]) -> BoardCardFacts {
        let preview = Self.preview(item.body)
        return BoardCardFacts(
            item: item,
            repoName: showRepoName ? BoardRepoPath.label(for: item.repoPath, in: repos) : nil,
            origin: Strings.backlogOrigin(file: item.entry.file), body: preview,
            titleMatches: SearchMatches.ranges(of: query, in: item.title),
            bodyMatches: preview.map { SearchMatches.ranges(of: query, in: $0) } ?? []
        )
    }

    private static func preview(_ body: String) -> String? {
        let text = body.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }
}
