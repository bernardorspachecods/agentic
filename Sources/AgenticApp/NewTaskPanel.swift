import AgenticCore
import AppKit

@MainActor
final class NewTaskPanel: NSPanel {
    var onCancel: (() -> Void)?
    private var centeredAt: CGPoint?

    init() {
        super.init(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        title = Strings.newPanelTitle
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        isMovableByWindowBackground = true
        isFloatingPanel = true
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = false
        isReleasedWhenClosed = false
        collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(appResigned), name: NSApplication.didResignActiveNotification, object: nil)
        center.addObserver(self, selector: #selector(appActivated), name: NSApplication.didBecomeActiveNotification, object: nil)
    }

    func fitContent(to size: CGSize) {
        guard size.width > 0, size.height > 0, contentLayoutRect.size != size else { return }
        setContentSize(size)
    }

    func recenter() {
        let target = PanelPlacement.centered(frame.size, in: Self.pointerArea ?? frame)
        centeredAt = PanelPlacement.topCenter(target)
        super.setFrame(target, display: false)
    }

    override func setFrame(_ frameRect: NSRect, display flag: Bool) {
        guard frameRect.size != frame.size else {
            super.setFrame(frameRect, display: flag)
            return
        }
        let target: NSRect
        if PanelPlacement.isMoved(frame, from: centeredAt) {
            target = PanelPlacement.resized(frame, to: frameRect.size, in: screen?.visibleFrame ?? frameRect)
        } else {
            target = PanelPlacement.centered(frameRect.size, in: Self.pointerArea ?? frameRect)
            centeredAt = PanelPlacement.topCenter(target)
        }
        super.setFrame(target, display: flag)
    }

    private static var pointerArea: NSRect? {
        let pointer = NSEvent.mouseLocation
        return (NSScreen.screens.first { $0.frame.contains(pointer) } ?? NSScreen.main)?.visibleFrame
    }

    override func sendEvent(_ event: NSEvent) {
        guard event.type == .leftMouseDown, attachedSheet == nil, PanelPlacement.isInHandle(
            event.locationInWindow, of: frame.size, height: DesignSystem.newTaskPanelHandleHeight
        ) else {
            super.sendEvent(event)
            return
        }
        makeKey()
        performDrag(with: event)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func cancelOperation(_ sender: Any?) {
        onCancel?()
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if super.performKeyEquivalent(with: event) { return true }
        return EditKeys.perform(event, in: self)
    }

    override func becomeKey() {
        super.becomeKey()
        Foreground.floatPanel(self)
    }

    override func resignKey() {
        super.resignKey()
        guard attachedSheet == nil, !NSApp.isActive else { return }
        Foreground.demotePanel(self)
    }

    @objc private func appResigned() {
        guard attachedSheet == nil else { return }
        Foreground.demotePanel(self)
    }

    @objc private func appActivated() {
        Foreground.floatPanel(self)
    }
}
