import AgenticCore
import SwiftUI

/// The board's sidebar: one repo row per repo whose folder exists, the same rows as the Notes sidebar
/// (`RepoSidebarRow`). Expanded, a repo shows its open cards per column. Selecting a row is the board's
/// repository filter: no selected row shows every repo, and a double-click on a row clears it. The list keeps
/// its own single-click selection. The search field filters the cards. It renders the model and sends intents;
/// it computes nothing.
struct BoardSidebar: View {
    @Bindable var model: BoardModel
    let expansion: RepoExpansion

    var body: some View {
        List(selection: selectionBinding) {
            ForEach(model.availableRepos) { repo in
                let count = model.repoCounts[repo.id] ?? .empty
                DisclosureGroup(isExpanded: expandedBinding(repo.id)) {
                    BoardColumnRow(title: Strings.columnTodo, count: count.todo)
                        .selectionDisabled()
                    BoardColumnRow(title: Strings.columnWorking, count: count.working)
                        .selectionDisabled()
                    BoardColumnRow(title: Strings.columnReview, count: count.review, needsAttention: count.needsReview)
                        .selectionDisabled()
                    BoardColumnRow(title: Strings.columnFailed, count: count.failed)
                        .selectionDisabled()
                } label: {
                    RepoSidebarRow(title: repo.name, count: count.open, needsAttention: count.needsReview)
                        .simultaneousGesture(TapGesture(count: 2).onEnded { model.select(repo: nil) })
                        .tag(repo.id)
                }
            }
        }
        .searchable(text: $model.query, prompt: Strings.searchPrompt)
    }

    private var selectionBinding: Binding<String?> {
        Binding(get: { model.selectedRepoID }, set: { model.select(repo: $0) })
    }

    private func expandedBinding(_ repoID: String) -> Binding<Bool> {
        Binding(
            get: { expansion.isExpanded(repoID) },
            set: { expansion.setExpanded(repoID, $0) }
        )
    }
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
