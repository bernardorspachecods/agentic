import AgenticCore
import Foundation

/// Builds the values a board card renders from one item and the listing it came from.
extension BoardModel {
    func facts(
        _ item: BoardItem, column: BoardColumnKind, showRepoName: Bool, repos: [Repo], tasks: [BkfTask],
        statesByTaskID: [String: ClaudeSessionStatus], mergeStatus: BkfMergeStatus?
    ) -> BoardCardFacts {
        let preview = Self.preview(item.body)
        var origin: String?
        var branch: String?
        var details: BoardCardDetails?
        if case .backlog(_, let entry) = item { origin = Strings.backlogOrigin(file: entry.file) }
        if case .task(let task) = item {
            branch = task.status == .todo ? nil : task.worktree?.branch
            let queue = task.status == .toMerge ? mergeStatus?.standing(ofTask: task.id) : nil
            details = BoardCardDetails.shown(BoardCardDetails.build(for: task, in: tasks, queue: queue), in: column)
        }
        var detailLines = BoardCardFacts.detailLines(origin: origin, branch: branch, details: details)
        if case .task(let task) = item, ClaudeBoardOverlay.isIdle(task, statesByTaskID: statesByTaskID) {
            detailLines.append(ClaudeBoardOverlay.idleDetail)
        }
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
