import AgenticCore
import SwiftUI

/// The search field and the list of notes, newest first.
struct NotesSidebar: View {
    @Bindable var model: NotesModel

    var body: some View {
        List(selection: selectionBinding) {
            ForEach(model.notes) { note in
                NoteRow(note: note)
                    .tag(note.id)
                    .contextMenu {
                        Button(Strings.deleteNote, systemImage: "trash", role: .destructive) {
                            model.delete(note.id)
                        }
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
        .toolbar {
            ToolbarItem {
                Button(Strings.newNote, systemImage: "square.and.pencil") {
                    model.newNote()
                }
                .help(Strings.newNote)
            }
        }
    }

    private var selectionBinding: Binding<String?> {
        Binding(get: { model.selection }, set: { model.select($0) })
    }

    @ViewBuilder
    private var emptyState: some View {
        if model.notes.isEmpty {
            if model.query.isEmpty {
                ContentUnavailableView(Strings.noNotes, systemImage: "note.text")
            } else {
                ContentUnavailableView(Strings.noResults, systemImage: "magnifyingglass")
            }
        }
    }
}

/// One row: the note's title.
private struct NoteRow: View {
    let note: NoteSummary

    var body: some View {
        Text(note.title)
            .lineLimit(1)
    }
}
