import SwiftUI

/// The "New Note" sheet: the repository the note goes to (the open note's, else the first available) and
/// Create or Cancel. The model creates the note and selects it.
struct NewNoteSheet: View {
    @Bindable var model: NotesModel
    @State private var repoID: String?

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
            Text(Strings.newNoteTitle)
                .textRole(.subtitle)
            Picker(Strings.repositoryLabel, selection: $repoID) {
                ForEach(model.availableRepos) { repo in
                    Text(repo.name).tag(Optional(repo.id))
                }
            }
            HStack {
                Spacer()
                Button(Strings.cancelButton, role: .cancel) {
                    model.cancelNewNote()
                }
                .keyboardShortcut(.cancelAction)
                Button(Strings.createNoteButton) {
                    if let repoID {
                        model.createNote(in: repoID)
                    }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(repoID == nil)
            }
        }
        .padding(DesignSystem.Space.lg)
        .frame(width: DesignSystem.sheetWidth)
        .onAppear {
            repoID = model.defaultRepoIDForNewNote
        }
    }
}
