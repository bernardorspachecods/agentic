import AgenticCore
import SwiftUI

/// The search field and the notes grouped by repository, as one flat list: each available repo is a row
/// with a chevron, and expanded, its notes follow it. The rows are built by `SidebarRows` in Core. The
/// repo rows and their expansion are shared with the Board sidebar (`RepoSidebarRow`, `RepoExpansion`).
/// While a search is not blank every repo shows expanded. The list takes the keyboard focus when shown.
struct NotesSidebar: View {
    @Bindable var model: NotesModel
    let expansion: RepoExpansion
    @FocusState private var isListFocused: Bool

    var body: some View {
        List(selection: selectionBinding) {
            ForEach(rows) { row in
                switch row {
                case .repo(let repo):
                    RepoSidebarRow(title: repo.name, count: repo.count, isExpanded: repo.isExpanded,
                                   hasChildren: repo.hasChildren, toggle: expansion.toggleAction(repo))
                case .note(let key, let title):
                    NoteRow(title: title)
                        .tag(key)
                        .padding(.leading, DesignSystem.sidebarChildIndent)
                        .contextMenu {
                            Button(Strings.deleteNote, systemImage: "trash", role: .destructive) {
                                model.requestDelete(key)
                            }
                        }
                case .column:
                    // Board rows only: the Notes list never builds one.
                    EmptyView()
                }
            }
        }
        .focused($isListFocused)
        .onAppear { isListFocused = true }
        .overlay { emptyState }
        .searchable(text: $model.query, prompt: Strings.searchPrompt)
    }

    private var rows: [SidebarRow] {
        SidebarRows.notes(sections: model.sections, collapsed: expansion.collapsed, searching: isSearching)
    }

    private var selectionBinding: Binding<NoteKey?> {
        Binding(get: { model.selection }, set: { model.select($0) })
    }

    /// True while the search is not blank: every repo then shows expanded, and the expansion is not changed.
    private var isSearching: Bool {
        !NoteRules.isBlank(model.query)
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

/// One note's row: the note's name.
private struct NoteRow: View {
    let title: String

    var body: some View {
        Text(title)
            .textRole(.body)
            .lineLimit(1)
    }
}
