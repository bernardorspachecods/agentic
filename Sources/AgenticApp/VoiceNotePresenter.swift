import AppKit
import Observation
import SwiftUI

@MainActor
final class VoiceNotePresenter {
    private let model: VoiceNoteModel
    private let panel: VoiceNotePanel
    private let hosting: NSHostingView<VoiceNoteView>

    init(model: VoiceNoteModel) {
        self.model = model
        hosting = NSHostingView(rootView: VoiceNoteView(model: model))
        panel = VoiceNotePanel(content: hosting)
        panel.onCancel = { [weak model] in model?.cancel() }
        watch()
    }

    private func watch() {
        withObservationTracking {
            _ = model.phase
            _ = model.recorderTranscript
            _ = model.isDictating
            _ = model.dictationProblem
            _ = model.filingText
            _ = model.draft
            _ = model.saveError
            _ = model.correctionProblem
            _ = model.lastSaved
        } onChange: { [weak self] in
            Task { @MainActor in
                self?.update()
                self?.watch()
            }
        }
    }

    private func update() {
        let phase = model.phase
        guard phase != .idle || model.lastSaved != nil else {
            Foreground.hide(panel)
            return
        }
        let wasVisible = panel.isVisible
        hosting.layoutSubtreeIfNeeded()
        panel.setContentSize(hosting.fittingSize)
        if !wasVisible {
            panel.center()
        }
        Foreground.showVoicePanel(panel, takesKeys: phase == .typing || phase == .preview)
    }
}
