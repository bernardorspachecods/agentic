import AgenticCore
import SwiftUI
import UniformTypeIdentifiers

/// The "New To-do" form, which the toolbar "+" opens and the New To-do panel shows. Its choice is Note, To-do, Task or
/// Claude in both places (`AddPresentation.offeredChoices`). Note makes a note from the description in the chosen repo
/// (`BoardModel.createNote`); the panel's Note needs text (`AddPresentation.canSubmitNote`). Add has a title; Start shows
/// the start options (`BoardStartForm`) and launches the to-do once it is created, titled by the description's first line.
/// The Claude choice takes no title and no description: it opens a session with no task in the chosen folder (`BoardModel.openSession`).
/// The repo (`AddRepoChoice` picks it, `AddRepoSelection` keeps it, and Task and Claude may use a folder outside the list
/// picked through Other…) and the description are kept when the choice changes. The model owns what is added, started and made. The choice opens by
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
    /// Asks the description's editor for the keys; each new value asks again (`focusField`).
    @State private var detailsFocusRequest = 0
    /// Changes when a request chooses a repo: a folder pick begun before it is then ignored (`beginFolderPick`).
    @State private var folderPickGeneration = 0
    /// The `folderPickGeneration` the open folder picker began under.
    @State private var folderPickStarted = 0
    /// True once the description stays shown under Note on the sheet: Note was chosen while the description held text.
    /// It then stays while the owner edits it, even if the text is cleared. The panel always shows it under Note.
    @State private var keepsDescription = false

    /// The choice opens on the draft's (a "+" in Notes, a selection's "New To-do…" or "Start Task…"), else on the
    /// last one used, Task the first time, from the first frame.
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
                    beginFolderPick()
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
            if showsDescriptionEditor {
                BoardSheetEditorSection(
                    label: Strings.descriptionField, text: $details,
                    prompt: descriptionRequired ? Strings.requiredField : nil,
                    height: choice == .start ? DesignSystem.boardStartSheetEditorHeight : DesignSystem.boardSheetEditorHeight,
                    focusRequest: detailsFocusRequest,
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
            if choice == .session, !NoteRules.isBlank(details) {
                Text(Strings.sessionIgnoresDescription())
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
            guard folderPickStarted == folderPickGeneration else { return }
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
                // The panel has no sheet to focus its first field, so the form takes the keys here, or a request's.
                if let request = model.addFormRequest { applyRequest(request) } else { focusField(for: choice) }
            }
        }
        .onChange(of: choice) { _, new in
            if new == .note { keepsDescription = !NoteRules.isBlank(details) }
            // Claude removes the description editor, so an unanswered focus request dies with it: the editor the next
            // choice shows starts unanswered and takes the keys only from a request made after this switch.
            if new == .session { detailsFocusRequest = 0 }
        }
        .onChange(of: model.addFormRequest) { _, request in
            if presentation == .panel, let request { applyRequest(request) }
        }
    }

    /// Applies a panel request to the form, as `AddFormRequest.applied` decides: the same code runs when the panel opens
    /// with the request and while it is open. A request with a repo also closes the folder picker, then the field of the
    /// choice takes the keys.
    private func applyRequest(_ request: AddFormRequest) {
        let result = request.applied(
            to: AddFormSelection(choice: choice, repoSelection: repoSelection), available: model.availableRepos.map(\.id)
        )
        choice = result.choice
        repoSelection = result.repoSelection
        if request.repoID != nil {
            folderPickGeneration += 1
            isChoosingFolder = false
        }
        focusField(for: result.choice)
    }

    /// Asks the first field of `choice` for the keys: Title for To-do, the description for Note and Task. Claude has none.
    /// Title is asked on the next turn, since its field may only now be shown for the choice.
    private func focusField(for choice: AddTaskChoice) {
        switch choice {
        case .add: DispatchQueue.main.async { titleFocused = true }
        case .note, .start: detailsFocusRequest += 1
        case .session: break
        }
    }

    /// Opens the folder picker of Other…, under the current `folderPickGeneration`.
    private func beginFolderPick() {
        folderPickStarted = folderPickGeneration
        isChoosingFolder = true
    }

    /// The heading in the caption style the form uses: "New Note" for Note, "Start Task" for Task, else "New To-do".
    private var heading: some View {
        Text(headingName)
            .textRole(.captionSecondary)
    }

    private var headingName: String {
        switch choice {
        case .note: Strings.newNote
        case .add: Strings.addTask
        case .start: Strings.startTaskTitle
        case .session: Strings.openSession(SessionLaunch.standard.agent)
        }
    }

    /// The description shows under Note as the presentation says, under To-do and Task always, and never under Claude.
    private var showsDescriptionEditor: Bool {
        switch choice {
        case .note: presentation.showsNoteDescription(kept: keepsDescription)
        case .add, .start: true
        case .session: false
        }
    }

    /// The start values when the Task choice is shown; nil for To-do and Note.
    private var startOrNil: BoardStartValues? {
        choice == .start ? startValues : nil
    }

    /// Where the choice creates: the form's repo, or under Task and Claude the folder outside the list in use.
    private var target: AddRepoTarget? {
        repoSelection.target(for: choice)
    }

    /// The description is required for Task, and for the panel's Note, where Create needs its text.
    private var descriptionRequired: Bool {
        choice == .start || (choice == .note && presentation == .panel)
    }

    /// Note needs a repo (and text in the panel); Claude needs a repo; To-do and Task need what `canAddTask` asks.
    private var isSubmittable: Bool {
        if choice == .note { return presentation.canSubmitNote(hasRepository: target != nil, text: details) }
        if choice == .session { return target != nil }
        return model.canAddTask(title: title, body: details, target: target, start: startOrNil)
    }

    private func submit() {
        guard let chosen = target else { return }
        BoardStartMemory.rememberAddChoice(choice)
        if choice == .note {
            if let repoID = chosen.listedRepoID { model.createNote(repoID: repoID, text: details) }
            return
        }
        if choice == .session {
            model.openSession(target: chosen)
            return
        }
        model.addTask(
            target: chosen, title: title, body: details,
            source: model.addDraft?.source ?? TaskDraft.manualSource,
            start: startOrNil
        )
    }
}
