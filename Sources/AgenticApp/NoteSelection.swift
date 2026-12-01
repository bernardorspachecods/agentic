import AppKit

@MainActor
enum NoteSelection {
    static func current() -> (text: String, range: NSRange, isFieldEditor: Bool)? {
        guard let textView = NSApp.keyWindow?.firstResponder as? NSTextView else { return nil }
        let range = textView.selectedRange()
        let text = range.length > 0 ? (textView.string as NSString).substring(with: range) : ""
        return (text, range, textView.isFieldEditor)
    }
}
