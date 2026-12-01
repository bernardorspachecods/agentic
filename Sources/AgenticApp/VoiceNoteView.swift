import SwiftUI

struct VoiceNoteView: View {
    let model: VoiceNoteModel

    var body: some View {
        content
            .padding(DesignSystem.Space.lg)
            .frame(width: panelWidth, alignment: .leading)
            .voiceNoteSurface()
    }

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

struct VoiceListeningSymbol: View {
    var body: some View {
        Image(systemName: DesignSystem.voiceNoteDictationSymbol)
            .symbolEffect(.variableColor.iterative)
            .voiceNoteSymbolColor(isActive: true)
            .frame(width: DesignSystem.voiceNoteSymbolWidth)
            .accessibilityLabel(Strings.voiceNoteListening)
    }
}

struct VoiceKeyHint: Identifiable {
    let key: String
    let action: String

    var id: String { key }
}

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

private struct VoiceFilingView: View {
    let transcript: String

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
            VoiceTranscriptText(text: transcript)
            VoiceStatusView(title: Strings.voiceNoteFiling, showsProgress: true)
        }
    }
}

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
