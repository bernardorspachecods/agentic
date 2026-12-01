import AppKit

@MainActor
enum FieldTabNavigation {
    static func moveFocus(from textView: NSTextView, backward: Bool) -> Bool {
        guard !textView.hasMarkedText() else { return false }
        guard let window = textView.window else { return true }
        if backward {
            window.selectKeyView(preceding: textView)
        } else {
            window.selectKeyView(following: textView)
        }
        return true
    }
}
