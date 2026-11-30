import AgenticCore
import AppKit
import Combine
import Foundation

/// Keeps the app running when its main window closes: the menu bar item and the usage polling
/// stay, and the app quits only through the standard Quit command (Cmd+Q or the Dock menu).
@MainActor
final class AgenticAppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    /// A development build shows "DEV" on its Dock icon. The Dock can drop a badge set before the app is
    /// registered with it, so it is set again on each activation. Assigned only when it differs.
    func applicationDidFinishLaunching(_ notification: Notification) {
        applyDockBadge()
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

/// The notes and Daily save hooks at app level, so they run with no window open. A window's `onReceive`
/// stops with the window; these do not. Notification delivery is synchronous, as before.
@MainActor
final class AppLifecycle {
    private var subscriptions: Set<AnyCancellable> = []

    init(notes: NotesModel, daily: DailyModel, voice: VoiceNoteModel) {
        NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)
            .sink { _ in
                MainActor.assumeIsolated {
                    _ = notes.flushPendingSave()
                    daily.flush()
                }
            }
            .store(in: &subscriptions)
        NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)
            .sink { _ in
                MainActor.assumeIsolated {
                    notes.prepareToQuit()
                    daily.flush()
                    // Without it, a request being sent leaves its command running after the app.
                    voice.cancel()
                }
            }
            .store(in: &subscriptions)
    }
}
