import AppKit
import SwiftUI

/// The menu bar panel's own window. `MenuPanelWindowCapture` fills it in when the panel's content
/// joins its window, and the panel closes itself through it before it acts. The key window is never
/// used for this, because another window may be key.
@MainActor
final class MenuPanelWindow {
    fileprivate(set) weak var window: NSWindow?

    /// Hides the panel. The menu bar item's own window is taken off the screen (`Foreground.hide`), not closed.
    func close() {
        if let window {
            Foreground.hide(window)
        }
    }
}

/// A background view of the panel that hands its hosting window to `MenuPanelWindow`. It draws
/// nothing and takes no clicks.
struct MenuPanelWindowCapture: NSViewRepresentable {
    let handle: MenuPanelWindow

    func makeNSView(context: Context) -> CaptureView {
        CaptureView(handle: handle)
    }

    func updateNSView(_ nsView: CaptureView, context: Context) {}

    final class CaptureView: NSView {
        private let handle: MenuPanelWindow

        init(handle: MenuPanelWindow) {
            self.handle = handle
            super.init(frame: .zero)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) {
            fatalError("CaptureView is created in code only")
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            handle.window = window
        }

        override func hitTest(_ point: NSPoint) -> NSView? {
            nil
        }
    }
}
