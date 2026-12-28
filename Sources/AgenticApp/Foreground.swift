import AgenticCore
import AppKit

@MainActor
enum Foreground {
    private static let stayBehind = StayBehind(channel: BuildChannel.current)
    private static let behindLevel = NSWindow.Level(rawValue: StayBehind.behindLevel)

    static func armAtLaunch() {
        guard stayBehind == .always else { return }
        NotificationCenter.default.addObserver(forName: NSWindow.didUpdateNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated {
                lowerWindows()
            }
        }
    }

    static func activateApp() {
        guard BuildChannel.current.takesForeground else { return }
        NSApplication.shared.activate()
    }

    @discardableResult
    static func runAlert(_ alert: NSAlert) -> NSApplication.ModalResponse {
        activateApp()
        return alert.runModal()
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

    static func showSidePanel(_ panel: NSPanel, takesFocus: Bool, pinned: Bool = false) {
        if BuildChannel.current.takesForeground {
            setLevel(pinned ? .normal : .floating, of: panel)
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
