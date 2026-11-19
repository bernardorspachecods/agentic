import AppKit

/// Reads the selected text of the notes editor. The only place that looks at the window's first
/// responder; it changes nothing in the editor or the note.
@MainActor
enum NoteSelection {
    /// The selected text of the key window's text view; nil when its first responder is not a text view.
    static func selectedText() -> String? {
        guard let textView = NSApp.keyWindow?.firstResponder as? NSTextView else { return nil }
        let range = textView.selectedRange()
        guard range.length > 0 else { return "" }
        return (textView.string as NSString).substring(with: range)
    }
}
