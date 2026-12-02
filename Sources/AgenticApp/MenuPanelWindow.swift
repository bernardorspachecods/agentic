import AppKit
import SwiftUI

@MainActor
final class MenuPanelWindow {
    fileprivate(set) weak var window: NSWindow?
    private var pinnedTop: CGFloat?
    private var pinnedLeft: CGFloat?
    private var contentHeight: CGFloat = 0
    private var observers: [NSObjectProtocol] = []

    fileprivate func adopt(_ window: NSWindow) {
        self.window = window
        window.hasShadow = false
        observers.forEach(NotificationCenter.default.removeObserver)
        let names = [NSWindow.didResizeNotification, NSWindow.didMoveNotification]
        observers = names.map { name in
            NotificationCenter.default.addObserver(forName: name, object: window, queue: nil) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.refit()
                }
            }
        }
    }

    func unpin() {
        pinnedTop = nil
        pinnedLeft = nil
    }

    func pinOrigin() {
        if let window {
            pinnedTop = window.frame.maxY
            pinnedLeft = window.frame.minX
            refit()
        }
    }

    fileprivate func fit(contentHeight: CGFloat) {
        self.contentHeight = contentHeight
        guard let window, contentHeight > 0 else { return }
        let height = window.frameRect(
            forContentRect: NSRect(x: 0, y: 0, width: window.frame.width, height: contentHeight)
        ).height
        let top = pinnedTop ?? window.frame.maxY
        let left = pinnedLeft ?? window.frame.minX
        let target = NSRect(x: left, y: top - height, width: window.frame.width, height: height)
        let current = window.frame
        if abs(target.minY - current.minY) > 0.5 || abs(target.height - current.height) > 0.5
            || abs(target.minX - current.minX) > 0.5 {
            window.setFrame(target, display: true)
        }
        window.hasShadow = false
    }

    private func refit() {
        fit(contentHeight: contentHeight)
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

        override func setFrameSize(_ newSize: NSSize) {
            super.setFrameSize(newSize)
            handle.fit(contentHeight: newSize.height)
        }

        override func hitTest(_ point: NSPoint) -> NSView? {
            nil
        }
    }
}
