import SwiftUI

/// The preview phase: the proposed line with its repo and section, both editable, the transcript, where
/// it was filed, and Save or Cancel. Return saves and Escape cancels; Save is disabled when `save()` would
/// refuse. Every edit is sent to the model, which keeps the draft.
struct VoiceNotePreviewForm: View {
    let model: VoiceNoteModel
    @FocusState private var isLineFocused: Bool

    var body: some View {
        if let draft = model.draft {
            VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
                repoPicker
                sectionField(draft)
                lineField(draft)
                Text(draft.transcript)
                    .textRole(.bodySecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                filedBy(draft)
                if let error = model.saveError {
                    Text(error)
                        .textRole(.explanation)
                }
                buttons(draft)
            }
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
                .sheetPrimaryButton(isEnabled: canSave)
        }
    }

    /// Save needs a repo that is available, and a line with text after the leading "- ".
    private func canSave(_ draft: VoiceNoteDraft) -> Bool {
        let repoChosen = model.availableRepos.contains { $0.id == draft.repoID }
        return repoChosen && Self.hasText(draft.line)
    }

    /// True when the line has text once its leading dash is removed.
    static func hasText(_ line: String) -> Bool {
        var text = line.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("-") {
            text.removeFirst()
        }
        return !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var repoBinding: Binding<String?> {
        Binding(get: { model.draft?.repoID }, set: { model.setRepo($0) })
    }

    private var sectionBinding: Binding<String> {
        Binding(get: { model.draft?.section ?? "" }, set: { model.setSection($0) })
    }

    private var lineBinding: Binding<String> {
        Binding(get: { model.draft?.line ?? "" }, set: { model.setLine($0) })
    }
}
