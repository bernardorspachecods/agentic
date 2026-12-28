import AgenticCore
import AppKit

@MainActor
enum CaretFollow {
    static func armAtLaunch() {
        NotificationCenter.default.addObserver(
            forName: NSTextView.didChangeSelectionNotification, object: nil, queue: nil
        ) { note in
            let old = (note.userInfo?["NSOldSelectedCharacterRange"] as? NSValue)?.rangeValue
            guard let textView = note.object as? NSTextView else { return }
            MainActor.assumeIsolated {
                guard let old, NSApp.currentEvent?.type == .keyDown, textView.window?.firstResponder === textView else { return }
                DispatchQueue.main.async { reveal(in: textView, previous: old) }
            }
        }
    }

    private static func reveal(in textView: NSTextView, previous: NSRange) {
        guard let offset = CaretReveal.offset(selection: textView.selectedRange(), previous: previous),
              let caret = lineRect(at: offset, in: textView) else { return }
        textView.scrollToVisible(caret.insetBy(dx: 0, dy: -DesignSystem.caretRevealMargin))
    }

    private static func lineRect(at offset: Int, in textView: NSTextView) -> NSRect? {
        guard let layout = textView.textLayoutManager, let content = layout.textContentManager else { return nil }
        let start = layout.documentRange.location
        let length = (textView.string as NSString).length
        for candidate in [min(offset, length), max(0, min(offset, length) - 1)] {
            guard let location = content.location(start, offsetBy: candidate),
                  let laidOut = NSTextRange(location: start, end: location) else { continue }
            layout.ensureLayout(for: laidOut)
            var found: CGRect?
            layout.enumerateTextSegments(
                in: NSTextRange(location: location), type: .standard, options: []
            ) { _, frame, _, _ in
                if frame.height > 0 { found = frame }
                return false
            }
            if let found {
                return found.offsetBy(dx: textView.textContainerOrigin.x, dy: textView.textContainerOrigin.y)
            }
        }
        return nil
    }
}
