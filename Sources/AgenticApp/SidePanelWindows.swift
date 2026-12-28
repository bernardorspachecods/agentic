import AppKit

@MainActor
final class SidePanelWindow: NSPanel {
    var onEscape: (() -> Void)?
    var onShortcut: ((NSEvent) -> Bool)?
    var onMouseDown: (() -> Void)?

    private static let everywhere: NSWindow.CollectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

    init() {
        super.init(
            contentRect: .zero,
            styleMask: [.titled, .fullSizeContentView, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isMovable = false
        animationBehavior = .none
        for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
            standardWindowButton(button)?.isHidden = true
        }
        isFloatingPanel = true
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = false
        isReleasedWhenClosed = false
        hasShadow = true
        collectionBehavior = Self.everywhere
    }

    func showPinnedRight(_ view: NSView, width: CGFloat) {
        let container = NSView(frame: NSRect(x: 0, y: 0, width: width, height: 0))
        view.frame = container.bounds
        view.autoresizingMask = [.minXMargin, .height]
        container.addSubview(view)
        contentView = container
    }

    func showsInMissionControl(_ shows: Bool) {
        collectionBehavior = shows ? Self.everywhere.union(.managed) : Self.everywhere
    }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .leftMouseDown { onMouseDown?() }
        super.sendEvent(event)
    }

    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func cancelOperation(_ sender: Any?) {
        onEscape?()
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if onShortcut?(event) == true { return true }
        if super.performKeyEquivalent(with: event) { return true }
        return EditKeys.perform(event, in: self)
    }
}

@MainActor
final class SidePanelTabWindow: NSPanel {
    init() {
        super.init(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        isFloatingPanel = true
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let tab = NSView()
        tab.wantsLayer = true
        tab.layer?.backgroundColor = DesignSystem.sidePanelTabColor.cgColor
        tab.layer?.cornerRadius = DesignSystem.sidePanelTabCornerRadius
        tab.layer?.maskedCorners = [.layerMinXMinYCorner, .layerMinXMaxYCorner]
        contentView = tab
    }
}
