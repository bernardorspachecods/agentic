import AgenticCore
import SwiftUI

/// The board's sidebar, as one flat list: one repo row per repo whose folder exists, the same rows as the
/// Notes sidebar (`RepoSidebarRow`), built by `SidebarRows` in Core. Expanded, a repo's nonempty column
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
                    RepoSidebarRow(title: repo.name, count: repo.count,
                                   isExpanded: repo.isExpanded, hasChildren: repo.hasChildren,
                                   toggle: expansion.toggleAction(repo))
                        .tag(repo.repoID)
                case .note:
                    // Notes rows only: the Board list never builds one.
                    EmptyView()
                case .column(_, let kind, let count):
                    BoardColumnRow(title: Strings.columnTitle(kind), count: count)
                        .padding(.leading, DesignSystem.sidebarChildIndent)
                        .selectionDisabled()
                }
            }
        }
        .focused($isListFocused)
        .onAppear { isListFocused = true }
        .sidebarKeyboard(rows: rows, selectedRepo: model.selectedRepoID, expansion: expansion, onEscape: clearFilter)
        .background(DoubleClickCatcher { model.select(repo: nil) })
        .searchable(text: $model.query, prompt: Strings.searchPrompt)
    }

    private var rows: [SidebarRow] {
        model.sidebarRows(collapsed: expansion.collapsed)
    }

    /// Escape clears the repo filter, as the double-click does, but not in the middle of a card drag.
    private func clearFilter() -> Bool {
        guard model.draggingID == nil, model.selectedRepoID != nil else { return false }
        model.select(repo: nil)
        return true
    }

    private var selectionBinding: Binding<String?> {
        Binding(get: { model.selectedRepoID }, set: { model.select(repo: $0) })
    }
}

/// One column's line under an expanded repo: the column's name and its card count. Not selectable.
private struct BoardColumnRow: View {
    let title: String
    let count: Int

    var body: some View {
        HStack {
            Text(title)
                .textRole(.body)
                .lineLimit(1)
            Spacer()
            Text("\(count)")
                .textRole(.captionSecondary)
        }
    }
}
