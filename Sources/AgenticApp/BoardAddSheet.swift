import AgenticCore
import SwiftUI
import UniformTypeIdentifiers

struct BoardAddSheet: View {
    @Bindable var model: BoardModel
    let presentation: AddPresentation
    @State private var repoSelection = AddRepoSelection(repoID: nil)
    @State private var isChoosingFolder = false
    @State private var title = ""
    @State private var details = ""
    @State private var choice: AddTaskChoice
    @State private var startValues = BoardStartMemory.values(visibility: UsageVisibility.stored())
    @FocusState private var titleFocused: Bool
    @State private var detailsFocusRequest = 0
    @State private var folderPickGeneration = 0
    @State private var folderPickStarted = 0
    @State private var keepsDescription = false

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
            applyPrefill()
            if let request = model.addFormRequest { applyRequest(request) } else { focusField(for: choice) }
        }
        .onChange(of: choice) { _, new in
            applyPrefill()
            if new == .note { keepsDescription = !NoteRules.isBlank(details) }
            if new == .session { detailsFocusRequest = 0 }
        }
        .onChange(of: model.addFormRequest) { _, request in
            if let request { applyRequest(request) }
        }
    }

    private func applyRequest(_ request: AddFormRequest) {
        let result = request.applied(
            to: AddFormSelection(choice: choice, repoSelection: repoSelection), available: model.availableRepos.map(\.id)
        )
        choice = result.choice
        repoSelection = result.repoSelection
        title = request.title(after: title)
        details = request.description(after: details)
        if request.repoID != nil {
            folderPickGeneration += 1
            isChoosingFolder = false
        }
        focusField(for: result.choice)
    }

    private func applyPrefill() {
        let adjusted = TaskPrefill.description(details, for: choice, prefill: TaskSettings.prefill())
        guard adjusted != details else { return }
        details = adjusted
        if choice == .start { detailsFocusRequest += 1 }
    }

    private func focusField(for choice: AddTaskChoice) {
        switch choice {
        case .add: DispatchQueue.main.async { titleFocused = true }
        case .note, .start: detailsFocusRequest += 1
        case .session: break
        }
    }

    private func beginFolderPick() {
        folderPickStarted = folderPickGeneration
        isChoosingFolder = true
    }

    private var heading: some View {
        Text(headingName)
            .textRole(.captionSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .gesture(WindowDragGesture())
            .allowsWindowActivationEvents(true)
    }

    private var headingName: String {
        switch choice {
        case .note: Strings.newNote
        case .add: Strings.addTask
        case .start: Strings.startTaskTitle
        case .session: Strings.openSession(SessionLaunch.standard.agent)
        }
    }

    private var showsDescriptionEditor: Bool {
        switch choice {
        case .note: presentation.showsNoteDescription(kept: keepsDescription)
        case .add, .start: true
        case .session: false
        }
    }

    private var startOrNil: BoardStartValues? {
        choice == .start ? startValues : nil
    }

    private var target: AddRepoTarget? {
        repoSelection.target(for: choice)
    }

    private var descriptionRequired: Bool {
        choice == .start || (choice == .note && presentation == .quick)
    }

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
        model.addTask(target: chosen, title: title, body: details, start: startOrNil)
    }
}
