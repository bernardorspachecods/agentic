import AgenticCore
import SwiftUI

/// The preview phase: the proposed line with its repo, file and section, all editable, a correction field,
/// the transcript, where it was filed, and Save or Cancel. Return in the correction field sends it to the
/// model and never saves; Return elsewhere saves when Save is enabled, and Escape cancels. Holding the space
/// bar dictates into the correction field. Every edit is sent to the model, which keeps the draft; the fields
/// are disabled outside the preview.
struct VoiceNotePreviewForm: View {
    let model: VoiceNoteModel
    @FocusState private var isLineFocused: Bool
    /// The correction field has focus: the Save default button does not take its Return.
    @State private var isCorrectionFocused = false

    var body: some View {
        if let draft = model.draft {
            VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
                repoPicker
                if draft.repoID != nil || draft.target == .daily {
                    filePicker(draft)
                }
                sectionField(draft)
                lineField(draft)
                correctionField
                Text(draft.transcript)
                    .textRole(.bodySecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                filedBy(draft)
                if let error = model.saveError {
                    Text(error)
                        .textRole(.explanation)
                }
                if let problem = model.dictationProblem ?? model.correctionProblem {
                    Text(problem)
                        .textRole(.explanation)
                }
                buttons(draft)
            }
            .disabled(model.phase != .preview)
            .onAppear { isLineFocused = true }
        }
    }

    private var repoPicker: some View {
        Picker(Strings.repositoryLabel, selection: repoBinding) {
            Text(Strings.voiceNoteChooseRepoPlaceholder).tag(String?.none)
            ForEach(model.availableRepos) { repo in
                Text(repo.name).tag(Optional(repo.id))
            }
        }
    }

    /// The file of the chosen repo a note goes into, or the Daily file, which needs no repo.
    private func filePicker(_ draft: VoiceNoteDraft) -> some View {
        Picker(Strings.voiceNoteFile, selection: targetBinding) {
            ForEach(model.files(ofRepo: draft.repoID ?? ""), id: \.self) { target in
                Text(Self.fileTitle(target)).tag(target)
            }
        }
    }

    private func sectionField(_ draft: VoiceNoteDraft) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.xs) {
            HStack(spacing: DesignSystem.Space.sm) {
                Text(Strings.voiceNoteSection)
                    .textRole(.captionSecondary)
                if draft.isNewSection {
                    Text(Strings.voiceNoteNewSection)
                        .textRole(.captionSecondary)
                }
            }
            HStack(spacing: DesignSystem.Space.sm) {
                TextField(Strings.voiceNoteSection, text: sectionBinding)
                    .textFieldStyle(.roundedBorder)
                sectionMenu(draft)
            }
        }
    }

    /// The chosen repo's existing sections, to pick from instead of typing.
    private func sectionMenu(_ draft: VoiceNoteDraft) -> some View {
        let sections = model.sections(ofRepo: draft.repoID ?? "", target: draft.target)
        return Menu {
            ForEach(sections, id: \.self) { name in
                Button(name) { model.setSection(name) }
            }
        } label: {
            Image(systemName: "chevron.down")
        }
        .accessibilityLabel(Strings.voiceNoteSectionMenu)
        .disabled(sections.isEmpty)
        .fixedSize()
    }

    private func lineField(_ draft: VoiceNoteDraft) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.xs) {
            Text(Strings.voiceNoteLine)
                .textRole(.captionSecondary)
            TextField(Strings.voiceNoteLine, text: lineBinding)
                .textFieldStyle(.roundedBorder)
                .focused($isLineFocused)
        }
    }

    /// Return sends the correction and clears the field. Holding the space bar dictates into it.
    private var correctionField: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.xs) {
            DictationField(
                placeholder: Strings.voiceNoteCorrectionPlaceholder,
                liveText: model.recorderTranscript,
                isDictating: model.isDictating,
                focusOnAppear: false,
                onHoldBegan: { model.startDictation() },
                onHoldEnded: { model.endDictation() },
                onDictationCancelled: { model.cancelDictation() },
                onFocusChange: { isCorrectionFocused = $0 },
                onSubmit: { model.submitCorrection($0) },
                onEscape: { model.cancel() }
            )
            Text(Strings.voiceNoteCorrectionHint)
                .textRole(.captionSecondary)
        }
    }

    @ViewBuilder
    private func filedBy(_ draft: VoiceNoteDraft) -> some View {
        if let host = draft.host {
            Text(Strings.voiceNoteFiledBy(host.label))
                .textRole(.captionSecondary)
        } else if let problem = draft.filingProblem {
            Text(problem)
                .textRole(.explanation)
        }
    }

    private func buttons(_ draft: VoiceNoteDraft) -> some View {
        HStack {
            Spacer()
            Button(Strings.cancelButton, role: .cancel) { model.cancel() }
                .keyboardShortcut(.cancelAction)
            let canSave = canSave(draft)
            Button(Strings.saveButton) { model.save() }
                .keyboardShortcut(canSave && !isCorrectionFocused ? .defaultAction : nil)
                .disabled(!canSave)
        }
    }

    /// Save needs a repo that is available, or the Daily file, and a line with text after the leading "- ".
    private func canSave(_ draft: VoiceNoteDraft) -> Bool {
        let repoChosen = model.availableRepos.contains { $0.id == draft.repoID }
        return (repoChosen || draft.target == .daily) && Self.hasText(draft.line)
    }

    /// True when the line has text once its leading dash is removed.
    static func hasText(_ line: String) -> Bool {
        var text = line.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("-") {
            text.removeFirst()
        }
        return !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// The name of a file in the file picker: `notes.md`, `notes2.md`, ..., `Daily` or `New file`.
    static func fileTitle(_ target: VoiceFilingTarget) -> String {
        switch target {
        case .note(let id): "\(id).md"
        case .newNote: Strings.voiceNoteNewFile
        case .daily: Strings.dailyTitle
        }
    }

    private var repoBinding: Binding<String?> {
        Binding(get: { model.draft?.repoID }, set: { model.setRepo($0) })
    }

    private var targetBinding: Binding<VoiceFilingTarget> {
        Binding(get: { model.draft?.target ?? .newNote }, set: { model.setTarget($0) })
    }

    private var sectionBinding: Binding<String> {
        Binding(get: { model.draft?.section ?? "" }, set: { model.setSection($0) })
    }

    private var lineBinding: Binding<String> {
        Binding(get: { model.draft?.line ?? "" }, set: { model.setLine($0) })
    }
}
