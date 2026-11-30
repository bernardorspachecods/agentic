import AppKit

/// The floating panel behind the New To-do form, which the menu bar rows and buttons show. It is non-activating,
/// so it takes the keys while the owner's windows stay where they are. It reports Escape (`onCancel`) to its
/// controller and nothing else closes it: losing key
/// status only drops it to the normal level, and clicking it floats it again, with its form kept. The one exception
/// is its own attached sheet, the form's folder picker, which takes the keys while it shows, so the panel keeps its
/// level until the sheet closes. Its content is replaced on each opening, so the form starts empty. Placement and
/// level come from `Foreground`.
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
        // No system frame or title bar: the hosted form draws its own rounded background (`NewTaskPanelController`),
        // and the window is transparent around it. The title is kept for the window's name.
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
        // The panel re-centers each time its content changes size, as To-do and Task change the form.
        NotificationCenter.default.addObserver(
            self, selector: #selector(contentResized), name: NSWindow.didResizeNotification, object: self
        )
    }

    /// Sizes the window to the form's size, as the form reports it. Nothing changes when the size is already that.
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
        // The folder picker of the form is a sheet of this panel and takes the keys; the panel keeps its level while it shows.
        guard attachedSheet == nil else { return }
        Foreground.demotePanel(self)
    }

    @objc private func contentResized() {
        Foreground.placePanel(self)
    }
}
