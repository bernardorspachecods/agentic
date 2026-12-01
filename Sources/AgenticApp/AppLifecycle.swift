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
                    voice.cancel()
                }
            }
            .store(in: &subscriptions)
    }
}
