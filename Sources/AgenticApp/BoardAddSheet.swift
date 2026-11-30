import AgenticCore
import SwiftUI
import UniformTypeIdentifiers

/// The "Add To-do" form, which the toolbar "+" opens and the "New Task…" panel shows. Its choice is Note, Add or Start
/// (`AddPresentation.offeredChoices`: the panel offers no Note). Note makes a note from the description in the chosen
/// repo (`BoardModel.createNote`). Add has a title; Start shows the start options (`BoardStartForm`) and launches the
/// to-do once it is created, titled by the description's first line. The repo (`AddRepoChoice` picks it, `AddRepoSelection`
/// keeps it, and Start may use a folder outside the list picked through Other…) and the description are kept when the
/// choice changes. The model owns what is added, started and made. The choice opens by
/// `AddPresentation.openingChoice`. The form is shown as the main window's sheet (`.sheet`) or in the panel (`.panel`).
/// Whichever it is, it shows the board's message with its OK, since the window's alert cannot present over the sheet;
/// the panel also takes the keys at once.
struct BoardAddSheet: View {
    @Bindable var model: BoardModel
    let presentation: AddPresentation
    @State private var repoSelection = AddRepoSelection(repoID: nil)
    /// True while the folder picker of Other… is shown; it is a sheet of this form.
    @State private var isChoosingFolder = false
    @State private var title = ""
    @State private var details = ""
    @State private var choice: AddTaskChoice
    @State private var startValues = BoardStartMemory.values(visibility: UsageVisibility.stored())
    @FocusState private var titleFocused: Bool
    /// Asks the description's editor for the keys once the panel shows it.
    @State private var detailsFocusRequested = false
    /// True once the description stays shown under Note: Note was chosen while the description held text. It then stays
    /// while the owner edits it, even if the text is cleared.
    @State private var keepsDescription = false

    /// The choice opens on the draft's (a "+" in Notes, a selection's "Add to Board…" or "Start Task…"), else on the
    /// last one used, Start the first time, from the first frame.
    init(model: BoardModel, presentation: AddPresentation) {
        self.model = model
        self.presentation = presentation
        _choice = State(initialValue: presentation.openingChoice(
            requested: model.addDraft?.choice, remembered: BoardStartMemory.addChoice()
        ))
    }

    var body: some View {
        BoardSheetLayout {
            heading
        } content: {
            Section {
                Picker(Strings.addOrStartLabel, selection: $choice) {
                    ForEach(presentation.offeredChoices, id: \.self) { option in
                        Text(Strings.addChoiceSegment(option)).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                BoardAddRepoMenu(repos: model.availableRepos, choice: choice, selection: $repoSelection) {
                    isChoosingFolder = true
                }
                if choice == .add {
                    TextField(Strings.titleField, text: $title, prompt: Text(Strings.requiredField))
                        .focused($titleFocused)
                }
            }
            if choice == .start {
                BoardStartForm(model: model, values: $startValues)
                if model.offersSelectionToggle {
                    Section {
                        Toggle(Strings.removeSelectionLabel, isOn: $startValues.removesSelection)
                    }
                }
            }
            if choice != .note || keepsDescription {
                BoardSheetEditorSection(
                    label: Strings.descriptionField, text: $details,
                    prompt: choice == .start ? Strings.requiredField : nil,
                    height: choice == .start ? DesignSystem.boardStartSheetEditorHeight : DesignSystem.boardSheetEditorHeight,
                    focus: detailsFocusRequested,
                    imagePaths: model.addImagePaths(details: details, target: target),
                    onPasteImage: { model.pastedImageMarkdown($0, folder: model.folderPath(for: target)) }
                )
            }
        } footer: {
            if let message = model.message {
                BoardSheetMessage(text: message) { model.dismissMessage() }
            }
            if choice == .start, let problem = model.startProblem(startValues) {
                Text(problem)
                    .textRole(.captionSecondary)
            }
            if choice == .start, model.keepsSelectionText(description: details, removes: startValues.removesSelection) {
                Text(Strings.selectionStaysInNote)
                    .textRole(.captionSecondary)
            }
            HStack {
                Spacer()
                Button(Strings.cancelButton, role: .cancel) {
                    model.cancelAddTask()
                }
                .keyboardShortcut(.cancelAction)
                // A form's message waits for its OK, so the primary button is not the default button while it shows.
                Button(Strings.addChoiceButton(choice)) { submit() }
                    .sheetPrimaryButton(isEnabled: !model.isStarting && model.message == nil && isSubmittable)
            }
        }
        .disabled(model.isStarting)
        .fileImporter(
            isPresented: $isChoosingFolder, allowedContentTypes: [.folder], allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first { repoSelection.pick(folder: url.path, available: model.availableRepos) }
            case .failure(let error):
                model.folderPickFailed(error)
            }
        }
        .onAppear {
            repoSelection = AddRepoSelection(repoID: model.openingAddRepoID(for: model.addDraft))
            title = model.addDraft?.title ?? ""
            details = model.addDraft?.body ?? ""
            keepsDescription = choice == .note && !NoteRules.isBlank(details)
            if presentation == .panel {
                // The panel has no sheet to focus its first field, so the form takes the keys here.
                if choice == .add { titleFocused = true } else { detailsFocusRequested = true }
            }
        }
        .onChange(of: choice) { _, new in
            if new == .note { keepsDescription = !NoteRules.isBlank(details) }
        }
    }

    /// The heading in the caption style the form uses: "New Note" for Note, "Start Task" for Start, else "Add To-do".
    private var heading: some View {
        Text(headingName)
            .textRole(.captionSecondary)
    }

    private var headingName: String {
        switch choice {
        case .note: Strings.newNoteTitle
        case .add: Strings.addTask
        case .start: Strings.startTaskTitle
        }
    }

    /// The start values when the Start choice is shown; nil for Add and Note.
    private var startOrNil: BoardStartValues? {
        choice == .start ? startValues : nil
    }

    /// Where the choice creates its to-do: the form's repo, or under Start the folder outside the list in use.
    private var target: AddRepoTarget? {
        repoSelection.target(for: choice)
    }

    /// Note needs a repo; Add and Start need what `canAddTask` asks.
    private var isSubmittable: Bool {
        if choice == .note { return target != nil }
        return model.canAddTask(title: title, body: details, target: target, start: startOrNil)
    }

    private func submit() {
        guard let chosen = target else { return }
        BoardStartMemory.rememberAddChoice(choice)
        if choice == .note {
            if let repoID = chosen.listedRepoID { model.createNote(repoID: repoID, text: details) }
            return
        }
        model.addTask(
            target: chosen, title: title, body: details,
            source: model.addDraft?.source ?? TaskDraft.manualSource,
            start: startOrNil
        )
    }
}
