import SwiftUI

/// The "Add To-do" sheet: the repo (the selected one, else the first), a choice of Add or Start, a title (Add
/// only) and a multi-line description. Start shows the start options (`BoardStartForm`) and launches the to-do
/// once it is created, titled by the description's first line. The model owns what is added and started. The
/// choice opens on the one used last, Start the first time. Add and Start share one Form and one width.
struct BoardAddSheet: View {
    @Bindable var model: BoardModel
    @State private var repoID: String?
    @State private var title = ""
    @State private var details = ""
    @State private var choice = BoardStartMemory.addChoice()
    @State private var startValues = BoardStartMemory.values()

    var body: some View {
        BoardSheetLayout {
            heading
        } content: {
            Section {
                Picker(Strings.addOrStartLabel, selection: $choice) {
                    ForEach(AddTaskChoice.allCases, id: \.self) { option in
                        Text(Strings.addChoiceName(option)).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .focusable(false)
                .focusEffectDisabled()
                Picker(Strings.repositoryLabel, selection: $repoID) {
                    ForEach(model.availableRepos) { repo in
                        Text(repo.name).tag(Optional(repo.id))
                    }
                }
                if choice == .add {
                    TextField(Strings.titleField, text: $title, prompt: Text(Strings.requiredField))
                }
            }
            if choice == .start {
                BoardStartForm(model: model, values: $startValues)
            }
            BoardSheetEditorSection(
                label: Strings.descriptionField, text: $details,
                height: choice == .start ? DesignSystem.boardStartSheetEditorHeight : DesignSystem.boardSheetEditorHeight
            )
        } footer: {
            if choice == .start, let problem = model.addStartProblem(body: details, values: startValues) {
                Text(problem)
                    .textRole(.captionSecondary)
            }
            HStack {
                Spacer()
                Button(Strings.cancelButton, role: .cancel) {
                    model.cancelAddTask()
                }
                .keyboardShortcut(.cancelAction)
                Button(Strings.addChoiceName(choice)) { submit() }
                    .sheetPrimaryButton(isEnabled: !model.isStarting && model.canAddTask(
                        title: title, body: details, repoID: repoID, start: startOrNil
                    ))
            }
        }
        .disabled(model.isStarting)
        .onAppear {
            repoID = model.addDraft?.repoID ?? model.defaultRepoIDForNewTask
            title = model.addDraft?.title ?? ""
            details = model.addDraft?.body ?? ""
        }
    }

    /// The heading in the caption style the Start Task sheet uses: "Start Task" for Start, else "Add To-do".
    private var heading: some View {
        Text(choice == .start ? Strings.startTaskTitle : Strings.addTask)
            .textRole(.captionSecondary)
    }

    /// The start values when the Start choice is shown; nil for Add.
    private var startOrNil: BoardStartValues? {
        choice == .start ? startValues : nil
    }

    private func submit() {
        guard let repoID else { return }
        BoardStartMemory.rememberAddChoice(choice)
        model.addTask(
            repoID: repoID, title: title, body: details,
            source: model.addDraft?.source ?? TaskDraft.manualSource,
            start: startOrNil
        )
    }
}
