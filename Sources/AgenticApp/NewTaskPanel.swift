import AppKit

@MainActor
final class NewTaskPanel: NSPanel {
    var onCancel: (() -> Void)?

    init() {
        super.init(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        title = Strings.addTask
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        isMovableByWindowBackground = true
        isFloatingPanel = true
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = false
        isReleasedWhenClosed = false
        collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        NotificationCenter.default.addObserver(
            self, selector: #selector(contentResized), name: NSWindow.didResizeNotification, object: self
        )
    }

    func fitContent(to size: CGSize) {
        guard size.width > 0, size.height > 0, contentLayoutRect.size != size else { return }
        setContentSize(size)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func cancelOperation(_ sender: Any?) {
        onCancel?()
    }

    override func becomeKey() {
        super.becomeKey()
        Foreground.floatPanel(self)
    }

    override func resignKey() {
        super.resignKey()
        guard attachedSheet == nil else { return }
        Foreground.demotePanel(self)
    }

    @objc private func contentResized() {
        Foreground.placePanel(self)
    }
}
