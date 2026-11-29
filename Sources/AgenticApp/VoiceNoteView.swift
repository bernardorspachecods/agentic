import SwiftUI

/// The voice note panel's content. It renders the model's phase and sends intents to it; it reads no
/// files and calls no model. The preview is `VoiceNotePreviewForm`; after a save, the idle phase shows the
/// confirmation for `VoiceNoteModel.confirmationSeconds`.
struct VoiceNoteView: View {
    let model: VoiceNoteModel

    var body: some View {
        content
            .padding(DesignSystem.Space.lg)
            .frame(width: DesignSystem.voiceNotePanelWidth, alignment: .leading)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .idle:
            if let saved = model.lastSaved {
                VoiceSavedView(saved: saved)
            }
        case .typing:
            VoiceTypingView(model: model)
        case .filing:
            VoiceFilingView(transcript: model.filingText)
        case .revising:
            VoiceRevisingView(model: model)
        case .preview:
            VoiceNotePreviewForm(model: model)
        }
    }
}

/// A title with a progress indicator, or a plain title: the preparing line.
private struct VoiceStatusView: View {
    let title: String
    var showsProgress = false

    var body: some View {
        HStack(spacing: DesignSystem.Space.sm) {
            if showsProgress {
                ProgressView()
                    .controlSize(.small)
            }
            Text(title)
                .textRole(.subtitle)
        }
    }
}

/// The typing phase: the compose field, which has focus as soon as it appears. Return files the text, Escape
/// cancels, and holding the space bar dictates into it. A dictation failure shows under the field.
private struct VoiceTypingView: View {
    let model: VoiceNoteModel

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            DictationField(
                placeholder: Strings.voiceNoteTypePrompt,
                liveText: model.recorderTranscript,
                isDictating: model.isDictating,
                focusOnAppear: true,
                onHoldBegan: { model.startDictation() },
                onHoldEnded: { model.endDictation() },
                onDictationCancelled: { model.cancelDictation() },
                onFocusChange: { _ in },
                onSubmit: { model.submitTyped($0) },
                onEscape: { model.cancel() }
            )
            if model.isDictating {
                Text(Strings.voiceNoteListening)
                    .textRole(.captionSecondary)
            }
            if let problem = model.dictationProblem {
                Text(problem)
                    .textRole(.explanation)
            }
            Text(Strings.voiceNoteTypeHint)
                .textRole(.captionSecondary)
        }
    }
}

/// The filing phase: the transcript, if any, and "Filing…" with a progress indicator.
private struct VoiceFilingView: View {
    let transcript: String

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
            VoiceTranscriptText(text: transcript)
            VoiceStatusView(title: Strings.voiceNoteFiling, showsProgress: true)
        }
    }
}

/// The revising phase: "Updating…" with a progress indicator, and Cancel, which keeps the draft as it was.
private struct VoiceRevisingView: View {
    let model: VoiceNoteModel

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
            VoiceStatusView(title: Strings.voiceNoteUpdating, showsProgress: true)
            Button(Strings.cancelButton) { model.cancelCorrection() }
        }
    }
}

/// The confirmation after a save: "Saved to <repo> › <file> › <section>", shown until the model clears it.
private struct VoiceSavedView: View {
    let saved: VoiceNoteSaved

    var body: some View {
        Text(Strings.voiceNoteSavedTo(repo: saved.repoName, file: saved.fileName, section: saved.section))
            .textRole(.subtitle)
    }
}

/// The live or filed transcript, shown only when there is text.
private struct VoiceTranscriptText: View {
    let text: String

    var body: some View {
        if !text.isEmpty {
            Text(text)
                .textRole(.body)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
