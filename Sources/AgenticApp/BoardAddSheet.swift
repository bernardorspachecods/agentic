import SwiftUI

/// The "Add To-do" sheet: the repo (the selected one, else the first), a title and a multi-line
/// description. Add is disabled until the title is not blank. The model owns what is added.
struct BoardAddSheet: View {
    @Bindable var model: BoardModel
    @State private var repoID: String?
    @State private var title = ""
    @State private var details = ""

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
            Text(Strings.addTask)
                .textRole(.subtitle)
            Picker(Strings.repositoryLabel, selection: $repoID) {
                ForEach(model.availableRepos) { repo in
                    Text(repo.name).tag(Optional(repo.id))
                }
            }
            TextField(Strings.titleField, text: $title)
            Text(Strings.descriptionField)
                .textRole(.captionSecondary)
            TextEditor(text: $details)
                .textRole(.body)
                .scrollContentBackground(.hidden)
                .padding(DesignSystem.Space.sm)
                .frame(height: DesignSystem.boardSheetEditorHeight)
                .sheetFieldBox()
            HStack {
                Spacer()
                Button(Strings.cancelButton, role: .cancel) {
                    model.cancelAddTask()
                }
                .keyboardShortcut(.cancelAction)
                let canAdd = model.canAddTask(title: title, repoID: repoID)
                Button(Strings.addTaskButton) { add(thenStart: false) }
                    .disabled(!canAdd)
                Button(Strings.addAndStartButton) { add(thenStart: true) }
                    .sheetPrimaryButton(isEnabled: canAdd)
            }
        }
        .padding(DesignSystem.Space.lg)
        .frame(width: DesignSystem.sheetWidth)
        .onAppear {
            repoID = model.addDraft?.repoID ?? model.defaultRepoIDForNewTask
            title = model.addDraft?.title ?? ""
            details = model.addDraft?.body ?? ""
        }
    }

    private func add(thenStart: Bool) {
        guard let repoID else { return }
        model.addTask(
            repoID: repoID, title: title, body: details,
            source: model.addDraft?.source ?? TaskDraft.manualSource, thenStart: thenStart
        )
    }
}
