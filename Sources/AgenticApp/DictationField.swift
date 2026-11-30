import AppKit
import Carbon.HIToolbox
import SwiftUI

/// The text field of a voice note capture, which also takes dictation. A short press of the space bar types a
/// space at the cursor. Held for `DictationTextView.holdSeconds` or more, it types nothing and dictation starts
/// there: `liveText` (the recorder's transcript) shows at the cursor while `isDictating` is true, and the release
/// ends it, leaving the final text in place. Return calls `onSubmit` with the text and clears the field. Escape
/// stops a dictation and removes its live text, or else calls `onEscape`.
///
/// The owner runs the recorder: `onHoldBegan` starts it, `onHoldEnded` stops it, and `onDictationCancelled` drops
/// it. The text itself stays in the field, not in the owner, so a typed text is never lost to a re-render.
struct DictationField: NSViewRepresentable {
    let placeholder: String
    /// The text role of the typed text, which sets its font: the body font unless the owner asks for another.
    var role: TextRole = .body
    let liveText: String
    let isDictating: Bool
    let focusOnAppear: Bool
    let onHoldBegan: () -> Void
    let onHoldEnded: () -> Void
    let onDictationCancelled: () -> Void
    let onFocusChange: (Bool) -> Void
    let onSubmit: (String) -> Void
    let onEscape: () -> Void

    func makeNSView(context: Context) -> DictationTextView {
        let view = DictationTextView()
        view.isRichText = false
        view.isAutomaticQuoteSubstitutionEnabled = false
        view.isAutomaticDashSubstitutionEnabled = false
        view.font = role.appKitFont
        view.textColor = TextRole.appKitBodyColor
        view.drawsBackground = false
        view.isVerticallyResizable = false
        view.isHorizontallyResizable = false
        view.autoresizingMask = [.width]
        view.textContainer?.widthTracksTextView = true
        view.textContainer?.heightTracksTextView = false
        view.textContainer?.containerSize = NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude)
        view.focusOnAppear = focusOnAppear
        apply(to: view)
        return view
    }

    func updateNSView(_ view: DictationTextView, context: Context) {
        apply(to: view)
        view.updateLive(liveText, dictating: isDictating)
    }

    static func dismantleNSView(_ view: DictationTextView, coordinator: ()) {
        view.teardown()
    }

    private func apply(to view: DictationTextView) {
        view.placeholder = placeholder
        view.lineFont = role.appKitFont
        view.onHoldBegan = onHoldBegan
        view.onHoldEnded = onHoldEnded
        view.onDictationCancelled = onDictationCancelled
        view.onFocusChange = onFocusChange
        view.onSubmit = onSubmit
        view.onEscape = onEscape
    }
}

/// The text view of `DictationField`. It reads the space bar's press and release itself, so a typed space goes
/// through AppKit's own editing at the selection, and the live transcript is written at the place dictation began.
@MainActor
final class DictationTextView: NSTextView {
    /// How long the space bar must stay down before dictation starts instead of a space being typed.
    static let holdSeconds: Double = 0.3

    var placeholder = ""
    /// The font of the text, which sizes the line and the placeholder.
    var lineFont = TextRole.appKitBodyFont
    var focusOnAppear = false
    var onHoldBegan: () -> Void = {}
    var onHoldEnded: () -> Void = {}
    var onDictationCancelled: () -> Void = {}
    var onFocusChange: (Bool) -> Void = { _ in }
    var onSubmit: (String) -> Void = { _ in }
    var onEscape: () -> Void = {}

    /// The space bar is down and its press is not yet resolved: typed as a space, or released after a hold.
    private var spaceIsDown = false
    /// Runs the hold: after `holdSeconds` it starts dictation. Cancelled by the release or by leaving the field.
    private var holdTask: Task<Void, Never>?
    /// The hold reached `holdSeconds`, so the release types nothing.
    private var holdFired = false
    /// Where the live text starts, nil when no dictation is shown here, and its length in UTF-16 units.
    private var liveStart: Int?
    private var liveLength = 0
    /// The live text as last written, so an unchanged transcript is not written again.
    private var liveShown = ""
    private var resignKeyObserver: NSObjectProtocol?
    private var didFocusOnAppear = false

    /// True from the hold's start until the owner's dictation has ended and its final text is in the field.
    private var isDictating: Bool { liveStart != nil }

    isolated deinit {
        if let resignKeyObserver {
            NotificationCenter.default.removeObserver(resignKeyObserver)
        }
    }

    // MARK: - Owner updates

    /// Shows `text` as the live transcript while the owner's dictation runs. When that dictation has ended, `text`
    /// is the final transcript and the field stops tracking the place.
    func updateLive(_ text: String, dictating: Bool) {
        guard isDictating else { return }
        showLive(text)
        if !dictating {
            liveStart = nil
            liveLength = 0
            liveShown = ""
        }
    }

    /// Ends a dictation in progress and stops the hold, as the field goes away.
    func teardown() {
        cancelHold()
        if isDictating {
            onHoldEnded()
        }
    }

    // MARK: - Keys

    override func keyDown(with event: NSEvent) {
        if hasMarkedText() {
            super.keyDown(with: event)
            return
        }
        switch Int(event.keyCode) {
        case Int(kVK_Space):
            // The auto-repeat of a held space bar is swallowed, so a hold types nothing.
            guard !event.isARepeat else { return }
            beginSpacePress()
        case Int(kVK_Return), Int(kVK_ANSI_KeypadEnter):
            guard !isDictating else { return }
            let text = string
            string = ""
            onSubmit(text)
        case Int(kVK_Escape):
            cancelHold()
            if isDictating {
                removeLive()
                onDictationCancelled()
            } else {
                onEscape()
            }
        default:
            // Other keys wait while dictation runs: a typed letter would move the live text's place.
            guard !isDictating else { return }
            super.keyDown(with: event)
        }
    }

    override func keyUp(with event: NSEvent) {
        guard Int(event.keyCode) == Int(kVK_Space) else {
            super.keyUp(with: event)
            return
        }
        guard spaceIsDown else { return }
        spaceIsDown = false
        cancelHold()
        if holdFired {
            holdFired = false
            if isDictating {
                onHoldEnded()
            }
        } else {
            insertText(" ", replacementRange: selectedRange())
        }
    }

    /// Tab and Shift+Tab move the focus, except while dictation runs: then they do nothing, as the other keys do.
    override func insertTab(_ sender: Any?) {
        guard !isDictating else { return }
        if !FieldTabNavigation.moveFocus(from: self, backward: false) {
            super.insertTab(sender)
        }
    }

    override func insertBacktab(_ sender: Any?) {
        guard !isDictating else { return }
        if !FieldTabNavigation.moveFocus(from: self, backward: true) {
            super.insertBacktab(sender)
        }
    }

    /// Escape reaches this view before the form's Cancel button when it stops a dictation, so the Cancel does not
    /// end the whole capture.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if isDictating, Int(event.keyCode) == Int(kVK_Escape) {
            keyDown(with: event)
            return true
        }
        return super.performKeyEquivalent(with: event)
    }

    private func beginSpacePress() {
        guard !spaceIsDown else { return }
        spaceIsDown = true
        holdFired = false
        holdTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.holdSeconds))
            guard !Task.isCancelled, let self else { return }
            self.holdFired = true
            self.beginLive()
        }
    }

    private func cancelHold() {
        holdTask?.cancel()
        holdTask = nil
    }

    // MARK: - Focus

    override func becomeFirstResponder() -> Bool {
        let became = super.becomeFirstResponder()
        if became {
            onFocusChange(true)
        }
        return became
    }

    override func resignFirstResponder() -> Bool {
        let resigned = super.resignFirstResponder()
        if resigned {
            leaveField()
            onFocusChange(false)
        }
        return resigned
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let resignKeyObserver {
            NotificationCenter.default.removeObserver(resignKeyObserver)
            self.resignKeyObserver = nil
        }
        guard let window else { return }
        // Losing key (another app or window) ends a dictation too: the release may never reach this field.
        resignKeyObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResignKeyNotification, object: window, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.leaveField() }
        }
        if focusOnAppear, !didFocusOnAppear {
            didFocusOnAppear = true
            Task { [weak self] in
                guard let self, let window = self.window else { return }
                window.makeFirstResponder(self)
            }
        }
    }

    /// Focus left the field: a hold in progress is dropped and a dictation ends, its final text staying in place.
    private func leaveField() {
        cancelHold()
        spaceIsDown = false
        holdFired = false
        if isDictating {
            onHoldEnded()
        }
    }

    // MARK: - Live text

    private func beginLive() {
        liveStart = selectedRange().upperBound
        liveLength = 0
        liveShown = ""
        onHoldBegan()
    }

    /// Writes `text` as the live text: a space first when the text before the place does not end in one.
    private func showLive(_ text: String) {
        guard let start = liveStart, text != liveShown else { return }
        let before = (string as NSString).substring(to: start)
        let needsSpace = !text.isEmpty && (before.last.map { !$0.isWhitespace } ?? false)
        let inserted = (needsSpace ? " " : "") + text
        textStorage?.replaceCharacters(in: NSRange(location: start, length: liveLength), with: inserted)
        liveLength = (inserted as NSString).length
        liveShown = text
        setSelectedRange(NSRange(location: start + liveLength, length: 0))
        invalidateIntrinsicContentSize()
        needsDisplay = true
    }

    /// Takes the live text out, for Escape: nothing is inserted.
    private func removeLive() {
        guard let start = liveStart else { return }
        textStorage?.replaceCharacters(in: NSRange(location: start, length: liveLength), with: "")
        setSelectedRange(NSRange(location: start, length: 0))
        liveStart = nil
        liveLength = 0
        liveShown = ""
        invalidateIntrinsicContentSize()
        needsDisplay = true
    }

    /// Edits are held back while dictation runs, so the live text keeps its place.
    override func shouldChangeText(in affectedCharRange: NSRange, replacementString: String?) -> Bool {
        !isDictating && super.shouldChangeText(in: affectedCharRange, replacementString: replacementString)
    }

    // MARK: - Layout and drawing

    /// One line, or as many as the text wraps to, at the field's width.
    override var intrinsicContentSize: NSSize {
        guard let layoutManager, let textContainer else {
            return NSSize(width: NSView.noIntrinsicMetric, height: 0)
        }
        layoutManager.ensureLayout(for: textContainer)
        let used = layoutManager.usedRect(for: textContainer).height
        let line = layoutManager.defaultLineHeight(for: lineFont)
        return NSSize(width: NSView.noIntrinsicMetric, height: max(used, line))
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        invalidateIntrinsicContentSize()
    }

    override func didChangeText() {
        super.didChangeText()
        invalidateIntrinsicContentSize()
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard string.isEmpty, !placeholder.isEmpty else { return }
        (placeholder as NSString).draw(
            at: textContainerOrigin,
            withAttributes: [.font: lineFont, .foregroundColor: TextRole.appKitPlaceholderColor]
        )
    }
}
