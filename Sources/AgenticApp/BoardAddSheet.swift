import AgenticCore
import SwiftUI

/// The "Add To-do" form: the repo (the selected one, else the first), a choice of Add or Start, a title (Add
/// only) and a multi-line description. Start shows the start options (`BoardStartForm`) and launches the to-do
/// once it is created, titled by the description's first line. The model owns what is added and started. The
/// choice opens on the one used last, Start the first time. Add and Start share one Form and one width. It is
/// shown as the main window's sheet (`.sheet`) or in the "New Task…" panel (`.panel`), where it also shows the
/// board's message with its OK, since the window's alert is not shown then, and takes the keys at once.
struct BoardAddSheet: View {
    @Bindable var model: BoardModel
    let presentation: AddPresentation
    @State private var repoID: String?
    @State private var title = ""
    @State private var details = ""
    @State private var choice: AddTaskChoice
    @State private var startValues = BoardStartMemory.values(visibility: UsageVisibility.stored())
    @FocusState private var titleFocused: Bool
    /// Asks the description's editor for the keys once the panel shows it.
    @State private var detailsFocusRequested = false

    /// The choice opens on the draft's (a selection's "Add to Board…" or "Start Task…"), else on the last one used,
    /// from the first frame.
    init(model: BoardModel, presentation: AddPresentation) {
        self.model = model
        self.presentation = presentation
        _choice = State(initialValue: model.addDraft?.choice ?? BoardStartMemory.addChoice())
    }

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
                        .focused($titleFocused)
                }
            }
            if choice == .start {
                BoardStartForm(model: model, values: $startValues)
            }
            BoardSheetEditorSection(
                label: Strings.descriptionField, text: $details,
                prompt: choice == .start ? Strings.requiredField : nil,
                height: choice == .start ? DesignSystem.boardStartSheetEditorHeight : DesignSystem.boardSheetEditorHeight,
                focus: detailsFocusRequested,
                imagePaths: model.addImagePaths(details: details, repoID: repoID),
                onPasteImage: { model.pastedImageMarkdown($0, folder: model.repoPath(id: repoID)) }
            )
        } footer: {
            if presentation == .panel, let message = model.message {
                Text(message)
                    .textRole(.body)
                HStack {
                    Spacer()
                    Button(Strings.okButton) { model.dismissMessage() }
                        .keyboardShortcut(.defaultAction)
                }
            }
            if choice == .start, let problem = model.startProblem(startValues) {
                Text(problem)
                    .textRole(.captionSecondary)
            }
            HStack {
                Spacer()
                Button(Strings.cancelButton, role: .cancel) {
                    model.cancelAddTask()
                }
                .keyboardShortcut(.cancelAction)
                // A panel's message waits for its OK, so Add is not the default button while it shows.
                Button(Strings.addChoiceName(choice)) { submit() }
                    .sheetPrimaryButton(isEnabled: !model.isStarting && model.message == nil && model.canAddTask(
                        title: title, body: details, repoID: repoID, start: startOrNil
                    ))
            }
        }
        .disabled(model.isStarting)
        .onAppear {
            repoID = model.addDraft?.repoID ?? model.defaultRepoIDForNewTask
            title = model.addDraft?.title ?? ""
            details = model.addDraft?.body ?? ""
            if presentation == .panel {
                // The panel has no sheet to focus its first field, so the form takes the keys here.
                if choice == .add { titleFocused = true } else { detailsFocusRequested = true }
            }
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
