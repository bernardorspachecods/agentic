import AppKit
import SwiftUI

/// A multi-line text editor for the board sheets, built on AppKit because SwiftUI's `TextEditor` cannot
/// intercept a paste. Its text is plain and bound to `text`, updated on every edit. A paste first goes to
/// `onPaste`, which returns the Markdown to insert at the selection (undoable), or nil to paste as usual.
/// `focusRequest` makes the text view the first responder once it is in a window: each new value asks again, so a
/// request that repeats takes the keys too. With no `onPaste`, every
/// paste is AppKit's, and Paste is validated as in any text view. Tab and Shift+Tab move the focus (`FieldTabNavigation`).
struct PasteImageTextEditor: NSViewRepresentable {
    @Binding var text: String
    var focusRequest = 0
    var onPaste: ((NSPasteboard) -> String?)? = nil

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        let textView = PasteImageTextView()
        textView.minSize = NSSize(width: 0, height: 0)
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.textContainer?.widthTracksTextView = true
        textView.isRichText = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.font = TextRole.appKitBodyFont
        textView.textColor = TextRole.appKitBodyColor
        textView.drawsBackground = false
        // A view made in code has no undo, so Cmd+Z would do nothing in a field that replaced a TextEditor.
        textView.allowsUndo = true
        textView.delegate = context.coordinator
        textView.onPaste = onPaste
        textView.string = text

        scrollView.documentView = textView
        scrollView.hasVerticalScroller = true
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? PasteImageTextView else { return }
        textView.onPaste = onPaste
        // Only a text that differs from the view is written, so the caret stays where the owner left it.
        if textView.string != text {
            textView.string = text
        }
        if focusRequest != context.coordinator.lastFocusRequest {
            context.coordinator.lastFocusRequest = focusRequest
            DispatchQueue.main.async {
                textView.window?.makeFirstResponder(textView)
            }
        }
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var text: Binding<String>
        /// The focus request the view last answered; 0 until one is made.
        var lastFocusRequest = 0

        init(text: Binding<String>) {
            self.text = text
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            text.wrappedValue = textView.string
        }
    }
}

/// The text view of `PasteImageTextEditor`: an image paste goes to `onPaste`; every other paste is AppKit's.
final class PasteImageTextView: NSTextView {
    var onPaste: ((NSPasteboard) -> String?)?

    override func insertTab(_ sender: Any?) {
        if !FieldTabNavigation.moveFocus(from: self, backward: false) {
            super.insertTab(sender)
        }
    }

    override func insertBacktab(_ sender: Any?) {
        if !FieldTabNavigation.moveFocus(from: self, backward: true) {
            super.insertBacktab(sender)
        }
    }

    override func paste(_ sender: Any?) {
        guard let onPaste, let markdown = onPaste(.general) else {
            super.paste(sender)
            return
        }
        // An empty result is an image paste that failed: the error is shown and nothing is inserted or pasted.
        if !markdown.isEmpty {
            insertText(markdown, replacementRange: selectedRange())
        }
    }

    /// Paste (Cmd+V and Edit > Paste) is enabled for an image too. A plain-text view enables it only for text, so
    /// without this an image on the clipboard leaves Paste disabled and Cmd+V does nothing.
    override func validateUserInterfaceItem(_ item: any NSValidatedUserInterfaceItem) -> Bool {
        if item.action == #selector(paste(_:)), onPaste != nil, ImagePaste.source(of: .general) != nil {
            return true
        }
        return super.validateUserInterfaceItem(item)
    }
}
