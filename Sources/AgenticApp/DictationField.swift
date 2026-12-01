import AppKit
import Carbon.HIToolbox
import SwiftUI

struct DictationField: NSViewRepresentable {
    let placeholder: String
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

@MainActor
final class DictationTextView: NSTextView {
    static let holdSeconds: Double = 0.3

    var placeholder = ""
    var lineFont = TextRole.appKitBodyFont
    var focusOnAppear = false
    var onHoldBegan: () -> Void = {}
    var onHoldEnded: () -> Void = {}
    var onDictationCancelled: () -> Void = {}
    var onFocusChange: (Bool) -> Void = { _ in }
    var onSubmit: (String) -> Void = { _ in }
    var onEscape: () -> Void = {}

    private var spaceIsDown = false
    private var holdTask: Task<Void, Never>?
    private var holdFired = false
    private var liveStart: Int?
    private var liveLength = 0
    private var liveShown = ""
    private var resignKeyObserver: NSObjectProtocol?
    private var didFocusOnAppear = false

    private var isDictating: Bool { liveStart != nil }

    isolated deinit {
        if let resignKeyObserver {
            NotificationCenter.default.removeObserver(resignKeyObserver)
        }
    }

    func updateLive(_ text: String, dictating: Bool) {
        guard isDictating else { return }
        showLive(text)
        if !dictating {
            liveStart = nil
            liveLength = 0
            liveShown = ""
        }
    }

    func teardown() {
        cancelHold()
        if isDictating {
            onHoldEnded()
        }
    }

    override func keyDown(with event: NSEvent) {
        if hasMarkedText() {
            super.keyDown(with: event)
            return
        }
        switch Int(event.keyCode) {
        case Int(kVK_Space):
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

    private func leaveField() {
        cancelHold()
        spaceIsDown = false
        holdFired = false
        if isDictating {
            onHoldEnded()
        }
    }

    private func beginLive() {
        liveStart = selectedRange().upperBound
        liveLength = 0
        liveShown = ""
        onHoldBegan()
    }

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

    override func shouldChangeText(in affectedCharRange: NSRange, replacementString: String?) -> Bool {
        !isDictating && super.shouldChangeText(in: affectedCharRange, replacementString: replacementString)
    }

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
