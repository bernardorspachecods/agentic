import AgenticCore
import SwiftUI

/// The preview phase: the proposed line first and largest, editable, then the repo, file and section as label-value
/// rows, a correction field, the transcript with where it was filed, and Save or Cancel. Return in the correction
/// field sends it to the model and never saves; Return elsewhere saves when Save is enabled, and Escape cancels.
/// Holding the space bar dictates into the correction field. Every edit is sent to the model, which keeps the draft;
/// the fields are disabled outside the preview.
struct VoiceNotePreviewForm: View {
    let model: VoiceNoteModel
    @FocusState private var isLineFocused: Bool
    /// The correction field has focus: the Save default button does not take its Return.
    @State private var isCorrectionFocused = false

    var body: some View {
        if let draft = model.draft {
            VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
                lineField
                fields(draft)
                correctionField
                transcriptLine(draft)
                problems(draft)
                buttons(draft)
            }
            .disabled(model.phase != .preview)
            .onAppear { isLineFocused = true }
        }
    }

    /// The repo, the file (when one applies) and the section, as label-value rows: the labels share one column and
    /// the controls start at the same edge.
    private func fields(_ draft: VoiceNoteDraft) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            fieldRow(Strings.repositoryLabel) { repoPicker }
            if draft.repoID != nil || draft.target == .daily {
                fieldRow(Strings.voiceNoteFile) { filePicker(draft) }
            }
            fieldRow(Strings.voiceNoteSection) { sectionControls(draft) }
        }
    }

    /// One label-value row: the label in the label column, then the control.
    private func fieldRow<Control: View>(_ title: String, @ViewBuilder control: () -> Control) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: DesignSystem.Space.md) {
            fieldLabel(title)
                .frame(width: DesignSystem.voiceNoteLabelWidth, alignment: .leading)
            control()
        }
    }

    private func fieldLabel(_ title: String) -> some View {
        Text(title)
            .textRole(.captionSecondary)
    }

    private var repoPicker: some View {
        Picker(Strings.repositoryLabel, selection: repoBinding) {
            Text(Strings.voiceNoteChooseRepoPlaceholder).tag(String?.none)
            ForEach(model.availableRepos) { repo in
                Text(repo.name).tag(Optional(repo.id))
            }
        }
        .labelsHidden()
    }

    /// The file of the chosen repo a note goes into, or the Daily file, which needs no repo.
    private func filePicker(_ draft: VoiceNoteDraft) -> some View {
        Picker(Strings.voiceNoteFile, selection: targetBinding) {
            ForEach(model.files(ofRepo: draft.repoID ?? ""), id: \.self) { target in
                Text(Self.fileTitle(target)).tag(target)
            }
        }
        .labelsHidden()
    }

    /// The section name, typed or picked from the chosen repo's existing sections, and the "New" tag when it is new.
    private func sectionControls(_ draft: VoiceNoteDraft) -> some View {
        HStack(spacing: DesignSystem.Space.sm) {
            TextField(Strings.voiceNoteSection, text: sectionBinding)
                .textFieldStyle(.roundedBorder)
            sectionMenu(draft)
            if draft.isNewSection {
                Text(Strings.voiceNoteNewSection)
                    .textRole(.captionSecondary)
                    .padding(.horizontal, DesignSystem.tagHorizontalInset)
                    .padding(.vertical, DesignSystem.tagVerticalInset)
                    .tagBackground()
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
        .menuIndicator(.hidden)
        .accessibilityLabel(Strings.voiceNoteSectionMenu)
        .disabled(sections.isEmpty)
        .fixedSize()
    }

    /// The line of the note: the largest text of the panel, with no box, so it reads as the note itself.
    private var lineField: some View {
        TextField(Strings.voiceNoteLine, text: lineBinding)
            .textFieldStyle(.plain)
            .textRole(.noteTitle)
            .focused($isLineFocused)
    }

    /// Return sends the correction and clears the field. Holding the space bar dictates into it, and the listening
    /// mark shows beside the field while it does.
    private var correctionField: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.xs) {
            HStack(spacing: DesignSystem.Space.sm) {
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
                if model.isDictating {
                    VoiceListeningSymbol()
                }
            }
            VoiceKeyHints(hints: [
                VoiceKeyHint(key: Strings.voiceNoteKeySpace, action: Strings.voiceNoteActionDictate),
                VoiceKeyHint(key: Strings.voiceNoteKeyReturn, action: Strings.voiceNoteActionSend),
            ])
        }
    }

    /// The transcript and "Filed by" on one secondary line, each only when it has text.
    @ViewBuilder
    private func transcriptLine(_ draft: VoiceNoteDraft) -> some View {
        let parts = [draft.transcript, draft.source.map { Strings.voiceNoteFiledBy($0.label) }]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
        if !parts.isEmpty {
            Text(parts.joined(separator: " · "))
                .textRole(.captionSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// The problems of the draft, each with its warning symbol: a failed save, a dictation or correction that
    /// failed, and a filing problem when no model filed the note.
    @ViewBuilder
    private func problems(_ draft: VoiceNoteDraft) -> some View {
        if let error = model.saveError {
            VoiceProblemText(text: error)
        }
        if let problem = model.dictationProblem ?? model.correctionProblem {
            VoiceProblemText(text: problem)
        }
        if draft.source == nil, let problem = draft.filingProblem {
            VoiceProblemText(text: problem)
        }
    }

    /// Cancel and Save, at the bottom right; Save is the prominent default button while it can save.
    private func buttons(_ draft: VoiceNoteDraft) -> some View {
        HStack {
            Spacer()
            Button(Strings.cancelButton, role: .cancel) { model.cancel() }
                .buttonStyle(.bordered)
                .keyboardShortcut(.cancelAction)
            let canSave = canSave(draft)
            Button(Strings.saveButton) { model.save() }
                .buttonStyle(.borderedProminent)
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
