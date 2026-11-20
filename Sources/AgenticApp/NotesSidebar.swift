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
                    ForEach(entries(of: section)) { entry in
                        NoteRow(note: entry.note)
                            .tag(entry.key)
                            .contextMenu {
                                Button(Strings.deleteNote, systemImage: "trash", role: .destructive) {
                                    model.requestDelete(entry.key)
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

    /// The rows of a repo's notes. A note's file name repeats across repos ("notes" in each), so each row
    /// is identified by its key, which includes the repo: one identity for the whole list.
    private func entries(of section: RepoSection) -> [NoteEntry] {
        section.notes.map { NoteEntry(key: NoteKey(repoID: section.repo.id, noteID: $0.id), note: $0) }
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

/// A note row's data, identified by its key across the whole list.
private struct NoteEntry: Identifiable {
    let key: NoteKey
    let note: NoteSummary

    var id: NoteKey { key }
}

/// One note's row: the note's name.
private struct NoteRow: View {
    let note: NoteSummary

    var body: some View {
        Text(note.title)
            .lineLimit(1)
    }
}
