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
        case .preparing:
            VoiceRecordingPreparingView(model: model)
        case .recording:
            VoiceRecordingView(model: model, isCorrection: false)
        case .correcting:
            VoiceRecordingView(model: model, isCorrection: true)
        case .typing:
            VoiceTypingView(model: model)
        case .filing:
            VoiceFilingView(transcript: model.filingText)
        case .revising:
            VoiceRevisingView(model: model)
        case .preview:
            VoiceNotePreviewForm(model: model)
        case .failed(let message):
            VoiceFailedView(message: message, model: model)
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

/// The preparing phase: "Getting ready…" with a Cancel, so a stalled model download or permission prompt
/// can always be left. The shortcut is ignored while preparing, and Escape does not reach a panel that is not key.
private struct VoiceRecordingPreparingView: View {
    let model: VoiceNoteModel

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
            VoiceStatusView(title: Strings.voiceNotePreparing, showsProgress: true)
            Button(Strings.cancelButton) { model.cancel() }
        }
    }
}

/// The recording phase: "Listening…", or "Listening for a correction…" for a spoken correction; the live
/// transcript, Stop and Cancel, and the stop hint. Cancel ends the capture, or only the correction.
private struct VoiceRecordingView: View {
    let model: VoiceNoteModel
    let isCorrection: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
            VoiceStatusView(title: isCorrection ? Strings.voiceNoteListeningCorrection : Strings.voiceNoteListening)
            VoiceTranscriptText(text: model.recorderTranscript)
            HStack(spacing: DesignSystem.Space.sm) {
                Button(Strings.voiceNoteStop) { model.toggle() }
                    .keyboardShortcut(.defaultAction)
                Button(Strings.cancelButton) { isCorrection ? model.cancelCorrection() : model.cancel() }
            }
            Text(Strings.voiceNoteStopHint)
                .textRole(.captionSecondary)
        }
    }
}

/// The typing phase: a text field that has focus as soon as it appears, with the hint. Return files
/// the text and Escape cancels. The panel is made key for this phase, so the field gets the keyboard.
private struct VoiceTypingView: View {
    let model: VoiceNoteModel
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            TextField(Strings.voiceNoteTypePrompt, text: textBinding)
                .textFieldStyle(.roundedBorder)
                .focused($isFocused)
                .onSubmit { model.submitTyped() }
                .onExitCommand { model.cancel() }
                .onAppear { isFocused = true }
            Text(Strings.voiceNoteTypeHint)
                .textRole(.captionSecondary)
        }
    }

    private var textBinding: Binding<String> {
        Binding(get: { model.typedText }, set: { model.setTypedText($0) })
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

/// The failed phase: the message and Close, which cancels the capture.
private struct VoiceFailedView: View {
    let message: String
    let model: VoiceNoteModel

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
            Text(message)
                .textRole(.explanation)
            HStack {
                Spacer()
                Button(Strings.closeButton) { model.cancel() }
            }
        }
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
