import AppKit

/// The Tab rule of the app's multi-line text fields, written once for the two `NSTextView` subclasses that follow it,
/// `PasteImageTextView` and `DictationTextView`. Tab and Shift+Tab move the window's focus to the next or the previous
/// key view, as they do in a single-line field, instead of inserting a tab. Option+Tab is not routed here: AppKit sends
/// it to `insertTabIgnoringFieldEditor(_:)`, which still inserts a tab.
@MainActor
enum FieldTabNavigation {
    /// Moves the focus from `textView` for Tab (`backward` false) or Shift+Tab (`backward` true). Returns false, and
    /// moves nothing, while `textView` has marked text, since an input method is composing: the caller then passes
    /// the key to AppKit. A `textView` outside a window has no key loop to move in, so the key does nothing there.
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
