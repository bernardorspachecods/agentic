import AppKit

/// The floating panel that shows a voice note while it runs. It never activates the app: it is shown
/// with `orderFrontRegardless`, so the app in front keeps focus. It can become key, but only the
/// presenter makes it key, for a typed capture, so its text field gets the keyboard.
final class VoiceNotePanel: NSPanel {
    /// Called on Escape while the panel is key. Escape from another app is not caught here.
    var onCancel: (() -> Void)?

    init(content: NSView) {
        // The style mask is fixed here: changing it after creation is unreliable.
        super.init(
            contentRect: .zero,
            styleMask: [.nonactivatingPanel, .titled, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        isFloatingPanel = true
        level = .floating
        hidesOnDeactivate = false
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isMovableByWindowBackground = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
            standardWindowButton(button)?.isHidden = true
        }
        contentView = content
    }

    override var canBecomeKey: Bool { true }

    override var canBecomeMain: Bool { false }

    override func cancelOperation(_ sender: Any?) {
        onCancel?()
    }
}
