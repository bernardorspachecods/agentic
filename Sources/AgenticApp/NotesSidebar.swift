import AgenticCore
import SwiftUI

enum NotesSidebarItem: Hashable {
    case daily
    case note(NoteKey)
}

struct NotesSidebar: View {
    @Bindable var model: NotesModel
    let expansion: RepoExpansion
    @FocusState private var isListFocused: Bool

    var body: some View {
        List(selection: selectionBinding) {
            if model.dailySectionShown {
                Section(Strings.dailyTitle) {
                    DailyRow()
                        .tag(NotesSidebarItem.daily)
                }
            }
            Section(Strings.repositoriesTitle) {
                ForEach(rows) { row in
                    switch row {
                    case .repo(let repo):
                        RepoSidebarRow(title: repo.name, count: repo.count, isExpanded: repo.isExpanded,
                                       hasChildren: repo.hasChildren, toggle: expansion.toggleAction(repo))
                    case .note(let key, let title):
                        NoteRow(title: title)
                            .tag(NotesSidebarItem.note(key))
                            .padding(.leading, DesignSystem.sidebarChildIndent)
                            .contextMenu {
                                Button(Strings.deleteNote, systemImage: "trash", role: .destructive) {
                                    model.requestDelete(key)
                                }
                            }
                    case .column:
                        EmptyView()
                    }
                }
            }
        }
        .focused($isListFocused)
        .onAppear { isListFocused = true }
        .overlay { emptyState }
        .sidebarKeyboard(rows: rows, selectedRepo: selectedRepo, expansion: expansion)
        .searchable(text: $model.query, prompt: Strings.searchPrompt)
    }

    private var rows: [SidebarRow] {
        model.sidebarRows(collapsed: expansion.collapsed)
    }

    private var selectedRepo: String? {
        model.showsDaily ? nil : model.selection?.repoID
    }

    private var selectionBinding: Binding<NotesSidebarItem?> {
        Binding(
            get: { model.showsDaily ? .daily : model.selection.map(NotesSidebarItem.note) },
            set: { item in
                switch item {
                case .daily: model.selectDaily()
                case .note(let key): model.select(key)
                case nil: model.select(nil)
                }
            }
        )
    }

    @ViewBuilder
    private var emptyState: some View {
        if model.sections.isEmpty {
            if NoteRules.isBlank(model.query) {
                QuietEmptyState(title: Strings.noRepos, detail: Strings.addReposInSettings)
            } else {
                QuietEmptyState(title: Strings.noResults)
            }
        }
    }
}

private struct DailyRow: View {
    var body: some View {
        HStack(spacing: DesignSystem.repoRowSpacing) {
            Image(systemName: "chevron.right")
                .frame(width: DesignSystem.repoChevronWidth)
                .hidden()
                .accessibilityHidden(true)
            Image(systemName: "calendar")
                .frame(width: DesignSystem.repoSymbolWidth)
            Text(DailyLocation.fileName)
                .textRole(.body)
                .lineLimit(1)
        }
    }
}

private struct NoteRow: View {
    let title: String

    var body: some View {
        Text(title)
            .textRole(.body)
            .lineLimit(1)
    }
}
