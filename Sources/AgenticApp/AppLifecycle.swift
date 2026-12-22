import AgenticCore
import AppKit
import Combine
import Foundation

@MainActor
final class AgenticAppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        WindowOpener.reopen?()
        return false
    }
}

@MainActor
enum WindowOpener {
    static var reopen: (() -> Void)?
}

@MainActor
final class AppLifecycle {
    private var subscriptions: Set<AnyCancellable> = []

    init(side: SidePanelModel) {
        NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)
            .sink { _ in
                MainActor.assumeIsolated { side.flushAll() }
            }
            .store(in: &subscriptions)
        NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)
            .sink { _ in
                MainActor.assumeIsolated { side.flushAll() }
            }
            .store(in: &subscriptions)
    }
}
