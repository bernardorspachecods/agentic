import AgenticCore
import AppKit
import SwiftUI

@MainActor
enum Foreground {
    private static let stayBehind = StayBehind(channel: BuildChannel.current, arguments: CommandLine.arguments)
    private static let behindLevel = NSWindow.Level(rawValue: StayBehind.behindLevel)
    private static var hasBeenActive = false
    private static weak var heldWindow: NSWindow?

    static func armAtLaunch() {
        guard stayBehind == .always else { return }
        NotificationCenter.default.addObserver(forName: NSWindow.didUpdateNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated {
                lowerWindows()
            }
        }
    }

    static func appBecameActive() {
        hasBeenActive = true
        guard stayBehind == .untilActive, let window = heldWindow else { return }
        setLevel(.normal, of: window)
        heldWindow = nil
    }

    static func activateApp() {
        guard BuildChannel.current.takesForeground else { return }
        NSApplication.shared.activate()
    }

    static func runAlert(_ alert: NSAlert) {
        activateApp()
        alert.runModal()
    }

    static func showPanel(_ panel: NSPanel) {
        if BuildChannel.current.takesForeground {
            setLevel(.floating, of: panel)
            panel.makeKeyAndOrderFront(nil)
        } else {
            setLevel(behindLevel, of: panel)
            panel.orderBack(nil)
        }
    }

    static func showSidePanel(_ panel: NSPanel, takesFocus: Bool) {
        if BuildChannel.current.takesForeground {
            setLevel(.floating, of: panel)
            if takesFocus {
                panel.makeKeyAndOrderFront(nil)
            } else {
                panel.orderFrontRegardless()
            }
        } else {
            setLevel(behindLevel, of: panel)
            panel.orderBack(nil)
        }
    }

    static func showOverlay(_ panel: NSPanel) {
        if BuildChannel.current.takesForeground {
            panel.orderFrontRegardless()
        } else {
            panel.orderBack(nil)
        }
    }

    static func hide(_ window: NSWindow) {
        window.orderOut(nil)
    }

    static func demotePanel(_ panel: NSPanel) {
        setLevel(BuildChannel.current.takesForeground ? .normal : behindLevel, of: panel)
    }

    static func floatPanel(_ panel: NSPanel) {
        setLevel(BuildChannel.current.takesForeground ? .floating : behindLevel, of: panel)
    }

    static func placePanel(_ panel: NSPanel) {
        let pointer = NSEvent.mouseLocation
        guard let area = (NSScreen.screens.first { $0.frame.contains(pointer) } ?? NSScreen.main)?.visibleFrame else {
            return
        }
        panel.setFrameOrigin(NSPoint(x: area.midX - panel.frame.width / 2, y: area.midY - panel.frame.height / 2))
    }

    static func prepare(_ window: NSWindow) {
        if !BuildChannel.current.takesForeground {
            window.collectionBehavior.insert(.canJoinAllSpaces)
        }
        if stayBehind.staysBehind(hasBeenActive: hasBeenActive) {
            setLevel(behindLevel, of: window)
            heldWindow = window
        }
    }

    private static func lowerWindows() {
        for window in NSApplication.shared.windows where StayBehind.lowers(level: window.level.rawValue) {
            setLevel(behindLevel, of: window)
        }
    }

    private static func setLevel(_ level: NSWindow.Level, of window: NSWindow) {
        if window.level != level {
            window.level = level
        }
    }
}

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
