import AgenticCore
import SwiftUI
import UniformTypeIdentifiers

struct NewTaskForm: View {
    @Bindable var model: NewTaskModel
    @State private var repoSelection = AddRepoSelection(repoID: nil)
    @State private var isChoosingFolder = false
    @State private var details = ""
    @State private var choice: AddTaskChoice
    @State private var startValues = NewTaskMemory.values(visibility: UsageVisibility.stored())
    @State private var openModel = NewTaskMemory.openModel()
    @State private var detailsFocusRequest = 0
    @State private var folderPickGeneration = 0
    @State private var folderPickStarted = 0

    init(model: NewTaskModel) {
        self.model = model
        _choice = State(initialValue: AddFormRules.openingChoice(
            requested: model.addDraft?.choice, remembered: NewTaskMemory.addChoice()
        ))
    }

    var body: some View {
        NewTaskFormLayout {
            heading
        } content: {
            Section {
                Picker(Strings.addOrStartLabel, selection: $choice) {
                    ForEach(AddTaskChoice.allCases, id: \.self) { option in
                        Text(Strings.addChoiceSegment(option)).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                NewTaskRepoMenu(repos: model.availableRepos, choice: choice, selection: $repoSelection) {
                    beginFolderPick()
                }
                if choice == .session {
                    NewTaskModelPicker(agent: SessionLaunch.agent, model: $openModel)
                }
            }
            if choice == .start {
                NewTaskStartSection(model: model, values: $startValues)
                if model.offersSelectionToggle {
                    Section {
                        Toggle(Strings.removeSelectionLabel, isOn: $startValues.removesSelection)
                    }
                }
            }
            if showsDescriptionEditor {
                NewTaskEditorSection(
                    label: Strings.descriptionField, text: $details,
                    prompt: descriptionRequired ? Strings.requiredField : nil,
                    height: choice == .start ? DesignSystem.newTaskFormStartEditorHeight : DesignSystem.newTaskFormEditorHeight,
                    focusRequest: detailsFocusRequest,
                    imagePaths: model.addImagePaths(details: details, target: target),
                    onPasteImage: { model.pastedImageMarkdown($0, folder: model.folderPath(for: target)) }
                )
            }
        } footer: {
            if let message = model.message {
                NewTaskFormMessage(text: message) { model.dismissMessage() }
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
            details = model.addDraft?.body ?? ""
            applyPrefill()
            if let request = model.addFormRequest { applyRequest(request) } else { focusField(for: choice) }
        }
        .onChange(of: choice) { _, new in
            applyPrefill()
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
    }

    private var headingName: String {
        switch choice {
        case .note: Strings.newNote
        case .start: Strings.startTaskTitle
        case .session: Strings.openSession(SessionLaunch.agent)
        }
    }

    private var showsDescriptionEditor: Bool {
        switch choice {
        case .note: true
        case .start: true
        case .session: false
        }
    }

    private var target: AddRepoTarget? {
        repoSelection.target(for: choice)
    }

    private var descriptionRequired: Bool {
        choice == .start || choice == .note
    }

    private var isSubmittable: Bool {
        if choice == .note {
            return AddFormRules.canSubmitNote(isOpen: model.isAddFormOpen, hasRepository: target != nil, text: details)
        }
        if choice == .session { return target != nil }
        return model.canAddTask(body: details, target: target, start: startValues)
    }

    private func submit() {
        guard let chosen = target else { return }
        NewTaskMemory.rememberAddChoice(choice)
        if choice == .note {
            if let repoID = chosen.listedRepoID { model.createNote(repoID: repoID, text: details) }
            return
        }
        if choice == .session {
            model.openSession(target: chosen, model: openModel)
            return
        }
        model.addTask(target: chosen, body: details, start: startValues)
    }
}
