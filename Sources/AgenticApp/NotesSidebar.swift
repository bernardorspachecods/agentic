import AgenticCore
import SwiftUI

/// The search field and the notes grouped by repository: each available repo is a row, and expanded it
/// lists its notes by name. The repo rows and their expansion are shared with the Board sidebar
/// (`RepoSidebarRow`, `RepoExpansion`). While a search is not blank every repo shows expanded.
struct NotesSidebar: View {
    @Bindable var model: NotesModel
    let expansion: RepoExpansion

    var body: some View {
        List(selection: selectionBinding) {
            ForEach(model.sections) { section in
                DisclosureGroup(isExpanded: expandedBinding(section.repo.id)) {
                    ForEach(section.notes) { note in
                        let key = NoteKey(repoID: section.repo.id, noteID: note.id)
                        NoteRow(note: note)
                            .tag(key)
                            .contextMenu {
                                Button(Strings.deleteNote, systemImage: "trash", role: .destructive) {
                                    model.requestDelete(key)
                                }
                            }
                    }
                } label: {
                    RepoSidebarRow(title: section.repo.name, count: section.notes.count)
                }
            }
        }
        .overlay { emptyState }
        .searchable(text: $model.query, prompt: Strings.searchPrompt)
    }

    private var selectionBinding: Binding<NoteKey?> {
        Binding(get: { model.selection }, set: { model.select($0) })
    }

    /// True while the search is not blank: every repo then shows expanded, and the expansion is not changed.
    private var isSearching: Bool {
        !NoteRules.isBlank(model.query)
    }

    private func expandedBinding(_ repoID: String) -> Binding<Bool> {
        Binding(
            get: { isSearching || expansion.isExpanded(repoID) },
            set: { if !isSearching { expansion.setExpanded(repoID, $0) } }
        )
    }

    @ViewBuilder
    private var emptyState: some View {
        if model.sections.isEmpty {
            if NoteRules.isBlank(model.query) {
                ContentUnavailableView(Strings.noRepos, systemImage: "folder", description: Text(Strings.addReposInSettings))
            } else {
                ContentUnavailableView(Strings.noResults, systemImage: "magnifyingglass")
            }
        }
    }
}

/// One note's row: the note's name.
private struct NoteRow: View {
    let note: NoteSummary

    var body: some View {
        Text(note.title)
            .lineLimit(1)
    }
}
