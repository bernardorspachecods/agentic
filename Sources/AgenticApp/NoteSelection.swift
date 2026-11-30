import AppKit

/// Reads the selected text of the key window's text view. The only place that looks at the window's first
/// responder; it changes nothing in the editor or the note.
@MainActor
enum NoteSelection {
    /// The selected text, its UTF-16 range, and whether the text view is a field editor (the search field's), whose
    /// text is not the note's. Nil when the first responder is not a text view. The text is "" with no selection.
    static func current() -> (text: String, range: NSRange, isFieldEditor: Bool)? {
        guard let textView = NSApp.keyWindow?.firstResponder as? NSTextView else { return nil }
        let range = textView.selectedRange()
        let text = range.length > 0 ? (textView.string as NSString).substring(with: range) : ""
        return (text, range, textView.isFieldEditor)
    }
}
