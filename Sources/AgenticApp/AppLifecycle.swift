import AgenticCore
import AppKit
import Combine
import Foundation

@MainActor
final class AgenticAppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        applyDockBadge()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        MainWindowOpener.open?()
        return true
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        applyDockBadge()
        Foreground.appBecameActive()
    }

    private func applyDockBadge() {
        let label: String? = BuildChannel.current.isDevelopment ? BuildChannel.labelText : nil
        if NSApp.dockTile.badgeLabel != label {
            NSApp.dockTile.badgeLabel = label
        }
    }
}

@MainActor
enum MainWindowOpener {
    static var open: (() -> Void)?
}

@MainActor
final class AppLifecycle {
    private var subscriptions: Set<AnyCancellable> = []

    init(notes: NotesModel, side: SidePanelModel) {
        NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)
            .sink { _ in
                MainActor.assumeIsolated {
                    _ = notes.flushPendingSave()
                    side.flushAll()
                }
            }
            .store(in: &subscriptions)
        NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)
            .sink { _ in
                MainActor.assumeIsolated {
                    notes.prepareToQuit()
                    side.flushAll()
                }
            }
            .store(in: &subscriptions)
    }
}
