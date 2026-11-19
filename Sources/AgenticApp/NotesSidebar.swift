import AgenticCore
import SwiftUI

/// The search field and the notes grouped by repository: a section per repo, each note shown by its name.
/// A repo with no notes is only its header, with the "+" that creates its first note.
struct NotesSidebar: View {
    @Bindable var model: NotesModel

    var body: some View {
        List(selection: selectionBinding) {
            ForEach(model.sections) { section in
                Section {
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
                } header: {
                    SectionHeader(repo: section.repo) { model.newNote(in: section.repo.id) }
                }
            }
        }
        .overlay { emptyState }
        .searchable(text: $model.query, prompt: Strings.searchPrompt)
        .navigationSplitViewColumnWidth(
            min: DesignSystem.sidebarMinWidth,
            ideal: DesignSystem.sidebarIdealWidth,
            max: DesignSystem.sidebarMaxWidth
        )
    }

    private var selectionBinding: Binding<NoteKey?> {
        Binding(get: { model.selection }, set: { model.select($0) })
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

/// One row: the note's name.
private struct NoteRow: View {
    let note: NoteSummary

    var body: some View {
        Text(note.title)
            .lineLimit(1)
    }
}

/// A repo's name, with a button that creates a note in it.
private struct SectionHeader: View {
    let repo: Repo
    let newNote: () -> Void

    var body: some View {
        HStack {
            Text(repo.name)
                .textRole(.groupTitle)
            Spacer()
            Button(Strings.newNote, systemImage: "plus", action: newNote)
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
                .help(Strings.newNote)
        }
        .padding(.leading, DesignSystem.Space.hairline)
        .padding(.trailing, DesignSystem.Space.md)
    }
}
