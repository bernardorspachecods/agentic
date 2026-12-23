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
    @State private var detailsFocusRequest = 0
    @State private var folderPickGeneration = 0
    @State private var folderPickStarted = 0

    init(model: NewTaskModel) {
        self.model = model
        _choice = State(initialValue: model.addDraft?.choice ?? .start)
    }

    var body: some View {
        NewTaskFormLayout {
            heading
        } content: {
            Section {
                Picker(Strings.addOrStartLabel, selection: $choice) {
                    ForEach(AddTaskChoice.allCases, id: \.self) { option in
                        Text(Strings.addChoiceSegment(option, agent: startValues.session.agent)).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                NewTaskRepoMenu(repos: model.availableRepos, choice: choice, selection: $repoSelection) {
                    beginFolderPick()
                }
            }
            if choice == .start {
                NewTaskStartSection(model: model, values: $startValues)
            }
            NewTaskEditorSection(
                label: Strings.descriptionField, text: $details,
                prompt: choice == .note ? Strings.requiredField : Strings.optionalField,
                height: choice == .start ? DesignSystem.newTaskFormStartEditorHeight : DesignSystem.newTaskFormEditorHeight,
                focusRequest: detailsFocusRequest,
                imagePaths: model.addImagePaths(details: details, target: target),
                onPasteImage: { model.pastedImageMarkdown($0, folder: model.folderPath(for: target)) }
            )
            if choice == .start {
                NewTaskModeSection(
                    mode: $startValues.mode, hasDescription: NewTaskModel.writtenDescription(details) != nil
                )
                if model.offersSelectionToggle {
                    Section {
                        Toggle(Strings.removeSelectionLabel, isOn: $startValues.removesSelection)
                    }
                }
            }
        } footer: {
            if let message = model.message {
                NewTaskFormMessage(text: message) { model.dismissMessage() }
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
            if let request = model.addFormRequest { applyRequest(request) } else { detailsFocusRequest += 1 }
        }
        .onChange(of: choice) {
            applyPrefill()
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
        let wasBlank = NoteRules.isBlank(details)
        details = request.description(after: details)
        if wasBlank { applyPrefill() }
        if request.repoID != nil {
            folderPickGeneration += 1
            isChoosingFolder = false
        }
        detailsFocusRequest += 1
    }

    private func applyPrefill() {
        let adjusted = TaskPrefill.description(details, for: choice, prefill: TaskSettings.prefill())
        guard adjusted != details else { return }
        details = adjusted
        if choice == .start { detailsFocusRequest += 1 }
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
        case .start: Strings.openSession(startValues.session.agent)
        }
    }

    private var target: AddRepoTarget? {
        repoSelection.target(for: choice)
    }

    private var isSubmittable: Bool {
        if choice == .note {
            return AddFormRules.canSubmitNote(isOpen: model.isAddFormOpen, hasRepository: target != nil, text: details)
        }
        return model.canStartSession(target: target, start: startValues)
    }

    private func submit() {
        guard let chosen = target else { return }
        if choice == .note {
            if let repoID = chosen.listedRepoID { model.createNote(repoID: repoID, text: details) }
            return
        }
        model.startSession(target: chosen, body: details, start: startValues)
    }
}
