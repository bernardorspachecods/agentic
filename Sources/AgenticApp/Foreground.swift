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
