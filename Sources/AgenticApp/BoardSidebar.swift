import AgenticCore
import SwiftUI

/// The board's sidebar: "All Repositories" and one repo row per repo whose folder exists, the same rows
/// as the Notes sidebar (`RepoSidebarRow`). Expanded, a repo shows its open cards per column. Selecting a row is
/// the board's repository filter, and the search field filters the cards. It renders the model and sends
/// intents; it computes nothing.
struct BoardSidebar: View {
    @Bindable var model: BoardModel
    let expansion: RepoExpansion

    var body: some View {
        List(selection: selectionBinding) {
            RepoSidebarRow(title: Strings.allRepositories, count: model.allRepoCount.open, needsAttention: model.allRepoCount.needsReview)
                .tag(BoardRepoRow.all)
            ForEach(model.availableRepos) { repo in
                let count = model.repoCounts[repo.id] ?? .empty
                DisclosureGroup(isExpanded: expandedBinding(repo.id)) {
                    BoardColumnRow(title: Strings.columnTodo, count: count.todo)
                        .selectionDisabled()
                    BoardColumnRow(title: Strings.columnWorking, count: count.working)
                        .selectionDisabled()
                    BoardColumnRow(title: Strings.columnReview, count: count.review, needsAttention: count.needsReview)
                        .selectionDisabled()
                } label: {
                    RepoSidebarRow(title: repo.name, count: count.open, needsAttention: count.needsReview)
                        .tag(BoardRepoRow.repo(repo.id))
                }
            }
        }
        .searchable(text: $model.query, prompt: Strings.searchPrompt)
    }

    private var selectionBinding: Binding<BoardRepoRow> {
        Binding(
            get: { model.selectedRepoID.map(BoardRepoRow.repo) ?? .all },
            set: { row in
                switch row {
                case .all: model.select(repo: nil)
                case .repo(let id): model.select(repo: id)
                }
            }
        )
    }

    private func expandedBinding(_ repoID: String) -> Binding<Bool> {
        Binding(
            get: { expansion.isExpanded(repoID) },
            set: { expansion.setExpanded(repoID, $0) }
        )
    }
}

/// What a sidebar row selects: every repo, or one repo by its id.
private enum BoardRepoRow: Hashable {
    case all
    case repo(String)
}

/// One column's line under an expanded repo: the column's name and its card count. Not selectable.
private struct BoardColumnRow: View {
    let title: String
    let count: Int
    var needsAttention = false

    var body: some View {
        HStack {
            Text(title)
                .textRole(.body)
                .lineLimit(1)
            Spacer()
            if needsAttention {
                AttentionDot()
            }
            Text("\(count)")
                .textRole(.captionSecondary)
        }
    }
}
