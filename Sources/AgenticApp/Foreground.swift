import AgenticCore
import AppKit
import SwiftUI

/// The one place the app activates itself or places a window. The agent test copy
/// (`BuildChannel.takesForeground` false) never activates: an agent drives it while the owner keeps
/// working, so its windows stay on screen behind the owner's.
@MainActor
enum Foreground {
    static func activateApp() {
        guard BuildChannel.current.takesForeground else { return }
        NSApplication.shared.activate()
    }

    /// Shows the app's floating panel where it is, without placing it. The app's own panel floats above the other
    /// apps' windows and takes the keys without activating the app. The agent test copy keeps it at the normal level,
    /// behind the owner's windows, and gives it no keys.
    static func showPanel(_ panel: NSPanel) {
        if BuildChannel.current.takesForeground {
            panel.level = .floating
            panel.makeKeyAndOrderFront(nil)
        } else {
            panel.level = .normal
            panel.orderBack(nil)
        }
    }

    /// A panel that loses key status drops to the normal level, so it stops floating over the window that was clicked.
    static func demotePanel(_ panel: NSPanel) {
        panel.level = .normal
    }

    /// A panel that becomes key floats again, as the owner came back to it.
    static func floatPanel(_ panel: NSPanel) {
        guard BuildChannel.current.takesForeground else { return }
        panel.level = .floating
    }

    /// Centers `panel` on the screen under the pointer, or on the main screen when the pointer is on none.
    static func placePanel(_ panel: NSPanel) {
        let pointer = NSEvent.mouseLocation
        guard let area = (NSScreen.screens.first { $0.frame.contains(pointer) } ?? NSScreen.main)?.visibleFrame else {
            return
        }
        panel.setFrameOrigin(NSPoint(x: area.midX - panel.frame.width / 2, y: area.midY - panel.frame.height / 2))
    }

    /// Called when a window shows the app's content. The agent test copy's window goes behind every
    /// other window and joins every Space: the accessibility API lists only windows on the current
    /// Space, so it stays reachable when the owner switches Space.
    static func prepare(_ window: NSWindow) {
        guard !BuildChannel.current.takesForeground else { return }
        window.collectionBehavior.insert(.canJoinAllSpaces)
        DispatchQueue.main.async {
            window.orderBack(nil)
        }
    }
}

/// A background view that hands its window to `Foreground.prepare` when it joins one. It draws nothing
/// and takes no clicks.
struct ForegroundWindowHook: NSViewRepresentable {
    func makeNSView(context: Context) -> HookView {
        HookView()
    }

    func updateNSView(_ nsView: HookView, context: Context) {}

    final class HookView: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let window {
                Foreground.prepare(window)
            }
        }

        override func hitTest(_ point: NSPoint) -> NSView? {
            nil
        }
    }
}
