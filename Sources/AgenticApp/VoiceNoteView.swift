import SwiftUI

/// The voice note panel's content, on a Liquid Glass surface. It renders the model's phase and sends intents to
/// it; it reads no files and calls no model. The preview is `VoiceNotePreviewForm`; after a save, the idle phase
/// shows the confirmation for `VoiceNoteModel.confirmationSeconds`, as wide as its line.
struct VoiceNoteView: View {
    let model: VoiceNoteModel

    var body: some View {
        content
            .padding(DesignSystem.Space.lg)
            .frame(width: panelWidth, alignment: .leading)
            .voiceNoteSurface()
    }

    /// The editing phases have the panel's fixed width; the confirmation takes only the width of its line.
    private var panelWidth: CGFloat? {
        model.phase == .idle ? nil : DesignSystem.voiceNotePanelWidth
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

/// The typing phase: the compose field, large, with a leading mark, which has focus as soon as it appears. Return
/// files the text, Escape cancels, and holding the space bar dictates into it. A dictation failure shows under it.
private struct VoiceTypingView: View {
    let model: VoiceNoteModel

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
            HStack(spacing: DesignSystem.Space.sm) {
                leadingMark
                DictationField(
                    placeholder: Strings.voiceNoteTypePrompt,
                    role: .noteTitle,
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
            }
            if let problem = model.dictationProblem {
                VoiceProblemText(text: problem)
            }
            VoiceKeyHints(hints: [
                VoiceKeyHint(key: Strings.voiceNoteKeySpace, action: Strings.voiceNoteActionDictate),
                VoiceKeyHint(key: Strings.voiceNoteKeyReturn, action: Strings.voiceNoteActionFile),
                VoiceKeyHint(key: Strings.voiceNoteKeyEscape, action: Strings.voiceNoteActionCancel),
            ])
        }
    }

    /// A pencil at rest; the listening waveform while a dictation runs.
    @ViewBuilder
    private var leadingMark: some View {
        if model.isDictating {
            VoiceListeningSymbol()
        } else {
            Image(systemName: DesignSystem.voiceNoteTypeSymbol)
                .voiceNoteSymbolColor(isActive: false)
                .frame(width: DesignSystem.voiceNoteSymbolWidth)
        }
    }
}

/// The listening mark: a waveform with a symbol effect, in the accent color. It shows while a dictation runs,
/// next to the field it fills.
struct VoiceListeningSymbol: View {
    var body: some View {
        Image(systemName: DesignSystem.voiceNoteDictationSymbol)
            .symbolEffect(.variableColor.iterative)
            .voiceNoteSymbolColor(isActive: true)
            .frame(width: DesignSystem.voiceNoteSymbolWidth)
            .accessibilityLabel(Strings.voiceNoteListening)
    }
}

/// One key and what it does, such as `space` to dictate.
struct VoiceKeyHint: Identifiable {
    let key: String
    let action: String

    var id: String { key }
}

/// The quiet hint row under a field: each key in a capsule, then what it does.
struct VoiceKeyHints: View {
    let hints: [VoiceKeyHint]

    var body: some View {
        HStack(spacing: DesignSystem.Space.md) {
            ForEach(hints) { hint in
                HStack(spacing: DesignSystem.Space.xs) {
                    Text(hint.key)
                        .textRole(.captionSecondary)
                        .padding(.horizontal, DesignSystem.tagHorizontalInset)
                        .padding(.vertical, DesignSystem.tagVerticalInset)
                        .tagBackground()
                    Text(hint.action)
                        .textRole(.captionSecondary)
                }
            }
        }
    }
}

/// A problem: a warning symbol, then the message. It sits under the field it concerns.
struct VoiceProblemText: View {
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: DesignSystem.Space.xs) {
            Image(systemName: DesignSystem.voiceNoteProblemSymbol)
                .foregroundStyle(DesignSystem.usageWarning)
            Text(text)
                .textRole(.explanation)
                .fixedSize(horizontal: false, vertical: true)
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
                .buttonStyle(.bordered)
        }
    }
}

/// The confirmation after a save: a check mark and "Saved to <repo> › <file> › <section>", shown until the model
/// clears it.
private struct VoiceSavedView: View {
    let saved: VoiceNoteSaved

    var body: some View {
        HStack(spacing: DesignSystem.Space.sm) {
            Image(systemName: DesignSystem.voiceNoteSavedSymbol)
                .voiceNoteSymbolColor(isActive: true)
            Text(Strings.voiceNoteSavedTo(repo: saved.repoName, file: saved.fileName, section: saved.section))
                .textRole(.subtitle)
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
