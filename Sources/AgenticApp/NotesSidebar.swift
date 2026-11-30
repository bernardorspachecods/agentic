import AgenticCore
import SwiftUI

/// What the notes list can select: the Daily document, or a note. It is app-side, not a Core type.
enum NotesSidebarItem: Hashable {
    case daily
    case note(NoteKey)
}

/// The Daily row, a section of its own at the top, and the search field and the notes grouped by repository,
/// as one flat list: each available repo is a row with a chevron, and expanded, its notes follow it. The rows
/// are built by `SidebarRows` in Core. The repo rows and their expansion are shared with the Board sidebar
/// (`RepoSidebarRow`, `RepoExpansion`). While a search is not blank every repo shows expanded, and the Daily
/// row is hidden. The list takes the keyboard focus when shown.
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
                        // Board rows only: the Notes list never builds one.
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

    /// The repo of the open note; none while Daily is shown, so the keys change no repo then.
    private var selectedRepo: String? {
        model.showsDaily ? nil : model.selection?.repoID
    }

    /// The one selection of the list: Daily while it is shown, otherwise the open note.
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

/// The Daily row: a calendar symbol and the file's name, in the same columns as a repo row's symbol and name.
/// The chevron column is reserved but drawn hidden, as on a repo row without children, so the names line up.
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

/// One note's row: the note's name.
private struct NoteRow: View {
    let title: String

    var body: some View {
        Text(title)
            .textRole(.body)
            .lineLimit(1)
    }
}
