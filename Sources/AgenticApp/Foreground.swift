import AgenticCore
import AppKit
import SwiftUI

/// The one place the app activates itself, orders a window or sets a window's level. The agent test copy
/// (`BuildChannel.takesForeground` false) never activates: an agent drives it while the owner keeps working, so its
/// windows stay on screen behind the owner's. Whether windows stay behind is `StayBehind`, read from the channel and
/// the launch arguments here and nowhere else.
@MainActor
enum Foreground {
    private static let stayBehind = StayBehind(channel: BuildChannel.current, arguments: CommandLine.arguments)
    private static let behindLevel = NSWindow.Level(rawValue: StayBehind.behindLevel)
    /// Whether the app has become active since it launched.
    private static var hasBeenActive = false
    /// The main window while it is held behind, so the owner's app can bring it forward on its first activation.
    private static weak var heldWindow: NSWindow?

    /// Arms the agent test copy's observer. Called once at launch. On every window update, each window of the app with a
    /// level from the behind level up to, not including, the status bar's goes to the behind level, so sheets (which take
    /// their parent's level), alerts and panels stay behind. The menu bar item and the menus keep their levels.
    static func armAtLaunch() {
        guard stayBehind == .always else { return }
        NotificationCenter.default.addObserver(forName: NSWindow.didUpdateNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated {
                lowerWindows()
            }
        }
    }

    /// Called when the app becomes active. The owner's app started with `--behind` brings its held main window to the
    /// normal level and never holds it again. The agent test copy never does.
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

    /// Runs `alert` modally in front of the owner's work. The caller decides whether to show it at all: the agent test
    /// copy never runs one, because a modal alert would wait on the owner's screen.
    static func runAlert(_ alert: NSAlert) {
        activateApp()
        alert.runModal()
    }

    /// Shows the app's floating panel where it is, without placing it. The app's own panel floats above the other
    /// apps' windows and takes the keys without activating the app. The agent test copy keeps it at the behind level,
    /// behind the owner's windows, and gives it no keys.
    static func showPanel(_ panel: NSPanel) {
        if BuildChannel.current.takesForeground {
            setLevel(.floating, of: panel)
            panel.makeKeyAndOrderFront(nil)
        } else {
            setLevel(behindLevel, of: panel)
            panel.orderBack(nil)
        }
    }

    /// Shows the voice note panel. The owner's app floats it, and a typed capture or a preview (`takesKeys`) makes it
    /// key, as before. The agent test copy orders it back at the behind level and gives it no keys.
    static func showVoicePanel(_ panel: NSPanel, takesKeys: Bool) {
        guard BuildChannel.current.takesForeground else {
            setLevel(behindLevel, of: panel)
            panel.orderBack(nil)
            return
        }
        setLevel(.floating, of: panel)
        if takesKeys && !panel.isKeyWindow {
            panel.makeKeyAndOrderFront(nil)
        } else {
            panel.orderFrontRegardless()
        }
    }

    /// Takes a window of the app off the screen without closing it.
    static func hide(_ window: NSWindow) {
        window.orderOut(nil)
    }

    /// A panel that loses key status drops to the idle level: normal in the owner's app, behind in the test copy, so it
    /// stops floating over the window that was clicked.
    static func demotePanel(_ panel: NSPanel) {
        setLevel(BuildChannel.current.takesForeground ? .normal : behindLevel, of: panel)
    }

    /// A panel that becomes key floats again, as the owner came back to it. The test copy keeps it behind.
    static func floatPanel(_ panel: NSPanel) {
        setLevel(BuildChannel.current.takesForeground ? .floating : behindLevel, of: panel)
    }

    /// Centers `panel` on the screen under the pointer, or on the main screen when the pointer is on none.
    static func placePanel(_ panel: NSPanel) {
        let pointer = NSEvent.mouseLocation
        guard let area = (NSScreen.screens.first { $0.frame.contains(pointer) } ?? NSScreen.main)?.visibleFrame else {
            return
        }
        panel.setFrameOrigin(NSPoint(x: area.midX - panel.frame.width / 2, y: area.midY - panel.frame.height / 2))
    }

    /// Called when a window shows the app's content. The level is set before the window is ordered front, so a held
    /// window is never shown over other apps' windows. The agent test copy's window goes behind every other window and
    /// joins every Space: the accessibility API lists only windows on the current Space, so it stays reachable when the
    /// owner switches Space.
    static func prepare(_ window: NSWindow) {
        if !BuildChannel.current.takesForeground {
            window.collectionBehavior.insert(.canJoinAllSpaces)
        }
        if stayBehind.staysBehind(hasBeenActive: hasBeenActive) {
            setLevel(behindLevel, of: window)
            heldWindow = window
        }
    }

    /// Puts each window of the app at a level the observer lowers at the behind level. The windows are few, and one
    /// already there is not assigned again.
    private static func lowerWindows() {
        for window in NSApplication.shared.windows where StayBehind.lowers(level: window.level.rawValue) {
            setLevel(behindLevel, of: window)
        }
    }

    /// Sets the level only when it differs, so the window is not touched again.
    private static func setLevel(_ level: NSWindow.Level, of window: NSWindow) {
        if window.level != level {
            window.level = level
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
