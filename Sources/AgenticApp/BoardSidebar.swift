import AgenticCore
import SwiftUI

/// The board's sidebar, as one flat list: one repo row per repo whose folder exists, the same rows as the
/// Notes sidebar (`RepoSidebarRow`), built by `SidebarRows` in Core. Expanded, a repo's three column
/// lines follow it. Selecting a repo row is the board's repository filter: no selected row shows every
/// repo, and a double-click anywhere on the list clears it (`DoubleClickCatcher`, so single clicks are
/// never delayed). The column lines cannot be selected. The search field filters the cards. It renders
/// the model and sends intents; it computes nothing. The list takes the keyboard focus when shown.
struct BoardSidebar: View {
    @Bindable var model: BoardModel
    let expansion: RepoExpansion
    @FocusState private var isListFocused: Bool

    var body: some View {
        List(selection: selectionBinding) {
            ForEach(rows) { row in
                switch row {
                case .repo(let repo):
                    RepoSidebarRow(title: repo.name, count: repo.count, needsAttention: repo.needsAttention,
                                   isExpanded: repo.isExpanded, hasChildren: repo.hasChildren,
                                   toggle: expansion.toggleAction(repo))
                        .tag(repo.repoID)
                case .note:
                    // Notes rows only: the Board list never builds one.
                    EmptyView()
                case .column(_, let status, let count, let needsAttention):
                    BoardColumnRow(title: title(of: status), count: count, needsAttention: needsAttention)
                        .padding(.leading, DesignSystem.sidebarChildIndent)
                        .selectionDisabled()
                }
            }
        }
        .focused($isListFocused)
        .onAppear { isListFocused = true }
        .background(DoubleClickCatcher { model.select(repo: nil) })
        .searchable(text: $model.query, prompt: Strings.searchPrompt)
    }

    private var rows: [SidebarRow] {
        SidebarRows.board(repos: model.availableRepos, counts: model.repoCounts, collapsed: expansion.collapsed)
    }

    private var selectionBinding: Binding<String?> {
        Binding(get: { model.selectedRepoID }, set: { model.select(repo: $0) })
    }

    private func title(of status: BkfStatus) -> String {
        switch status {
        case .todo: Strings.columnTodo
        case .working: Strings.columnWorking
        case .review: Strings.columnReview
        case .failed: Strings.columnFailed
        case .done: Strings.columnDone
        }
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
