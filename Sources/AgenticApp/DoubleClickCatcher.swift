import AppKit
import SwiftUI

/// Calls `action` when the user double-clicks inside the area it sits behind. The double-click is caught
/// in AppKit: a local event monitor sees every left mouse down and always passes it on, so the list under
/// it gets each click at once. A SwiftUI double-tap gesture would delay every single click while it waits
/// to tell a single from a double click. This is the only place that reads mouse events.
struct DoubleClickCatcher: NSViewRepresentable {
    let action: @MainActor () -> Void

    func makeNSView(context: Context) -> CatcherView {
        CatcherView(action: action)
    }

    func updateNSView(_ view: CatcherView, context: Context) {
        view.action = action
    }

    @MainActor
    final class CatcherView: NSView {
        var action: @MainActor () -> Void
        private var monitor: Any?

        init(action: @escaping @MainActor () -> Void) {
            self.action = action
            super.init(frame: .zero)
        }

        required init?(coder: NSCoder) {
            return nil
        }

        /// Never takes a click: the list under it keeps every event.
        override func hitTest(_ point: NSPoint) -> NSView? {
            nil
        }

        /// The monitor lives while the view is in a window, so a removed sidebar stops listening.
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if window == nil {
                removeMonitor()
            } else {
                installMonitor()
            }
        }

        private func installMonitor() {
            guard monitor == nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
                // Local monitors run on the main thread, where AppKit delivers every mouse event.
                MainActor.assumeIsolated { self?.handle(event) }
                return event
            }
        }

        private func removeMonitor() {
            if let monitor {
                NSEvent.removeMonitor(monitor)
            }
            monitor = nil
        }

        /// A second click inside this view's area, in the same window, calls the action.
        private func handle(_ event: NSEvent) {
            guard event.clickCount == 2, event.window === window else { return }
            let point = convert(event.locationInWindow, from: nil)
            guard bounds.contains(point) else { return }
            action()
        }
    }
}
