import AppKit
import SwiftUI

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
        if textView.string != text {
            textView.string = text
        }
        if focusRequest != context.coordinator.lastFocusRequest {
            context.coordinator.lastFocusRequest = focusRequest
            DispatchQueue.main.async {
                textView.window?.makeFirstResponder(textView)
                textView.setSelectedRange(NSRange(location: (textView.string as NSString).length, length: 0))
            }
        }
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var text: Binding<String>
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
        if !markdown.isEmpty {
            insertText(markdown, replacementRange: selectedRange())
        }
    }

    override func validateUserInterfaceItem(_ item: any NSValidatedUserInterfaceItem) -> Bool {
        if item.action == #selector(paste(_:)), onPaste != nil, ImagePaste.source(of: .general) != nil {
            return true
        }
        return super.validateUserInterfaceItem(item)
    }
}
