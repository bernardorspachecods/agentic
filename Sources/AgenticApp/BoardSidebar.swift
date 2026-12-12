import AgenticCore
import SwiftUI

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
                    EmptyView()
                case .todo(_, let count):
                    BoardTodoRow(count: count)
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

    private func clearFilter() -> Bool {
        guard model.selectedRepoID != nil else { return false }
        model.select(repo: nil)
        return true
    }

    private var selectionBinding: Binding<String?> {
        Binding(get: { model.selectedRepoID }, set: { model.select(repo: $0) })
    }
}

private struct BoardTodoRow: View {
    let count: Int

    var body: some View {
        HStack {
            Text(Strings.todoList)
                .textRole(.body)
                .lineLimit(1)
            Spacer()
            Text("\(count)")
                .textRole(.captionSecondary)
        }
    }
}
