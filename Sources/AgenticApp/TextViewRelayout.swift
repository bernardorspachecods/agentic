import AppKit

@MainActor
enum TextViewRelayout {
    static func armAtLaunch() {
        NotificationCenter.default.addObserver(
            forName: NSView.frameDidChangeNotification, object: nil, queue: nil
        ) { notification in
            guard let textView = notification.object as? NSTextView else { return }
            DispatchQueue.main.async { textView.needsLayout = true }
        }
    }
}
