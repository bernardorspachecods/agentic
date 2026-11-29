import AppKit
import Observation
import SwiftUI

/// Shows the voice note panel while a capture is open, and for the save confirmation after a save, then
/// hides it. It is created once, at app level, like `PanelLaunchAlert`, and needs no main window. It watches
/// the model's phase and what the panel shows (the live transcript, the preview's draft and errors, the
/// confirmation), which change its height, and re-arms after each change.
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

    /// Arms one observation of what the panel shows. `onChange` runs off the main actor, so the
    /// update hops to it and the observation is armed again from there.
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
            panel.orderOut(nil)
            return
        }
        let wasVisible = panel.isVisible
        hosting.layoutSubtreeIfNeeded()
        panel.setContentSize(hosting.fittingSize)
        if !wasVisible {
            panel.center()
        }
        // A typed capture and a preview take the keyboard; the confirmation and the rest do not.
        if (phase == .typing || phase == .preview) && !panel.isKeyWindow {
            panel.makeKeyAndOrderFront(nil)
        } else {
            panel.orderFrontRegardless()
        }
    }
}
