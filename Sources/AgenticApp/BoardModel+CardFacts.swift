import AgenticCore
import Foundation

extension BoardModel {
    func facts(_ item: BoardItem, showRepoName: Bool, repos: [Repo]) -> BoardCardFacts {
        let preview = Self.preview(item.body)
        var origin: String?
        if case .backlog(_, let entry) = item { origin = Strings.backlogOrigin(file: entry.file) }
        let detailLines = BoardCardFacts.detailLines(origin: origin, branch: nil, details: nil)
        return BoardCardFacts(
            item: item, title: item.title,
            repoName: showRepoName ? BoardRepoPath.label(for: item.repoPath, in: repos) : nil,
            detailLines: detailLines, body: preview,
            titleMatches: SearchMatches.ranges(of: query, in: item.title),
            bodyMatches: preview.map { SearchMatches.ranges(of: query, in: $0) } ?? [],
            primary: BoardActions.primary(for: item), menu: BoardActions.menu(for: item)
        )
    }

    private static func preview(_ body: String) -> String? {
        let text = body.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }
}
