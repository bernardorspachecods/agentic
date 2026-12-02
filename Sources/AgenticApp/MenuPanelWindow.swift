import AppKit
import SwiftUI

@MainActor
final class MenuPanelWindow {
    fileprivate(set) weak var window: NSWindow?

    fileprivate func adopt(_ window: NSWindow) {
        self.window = window
        window.hasShadow = false
    }

    func close() {
        if let window {
            Foreground.hide(window)
        }
    }
}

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
            if let window {
                handle.adopt(window)
            }
        }

        override func hitTest(_ point: NSPoint) -> NSView? {
            nil
        }
    }
}
