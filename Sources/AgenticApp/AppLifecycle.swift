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

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if QuitGuard.keepText?() != false { return .terminateNow }
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = Strings.quitUnsavedTitle
        alert.informativeText = Strings.quitUnsavedMessage
        alert.addButton(withTitle: Strings.cancelButton)
        alert.addButton(withTitle: Strings.quitAnywayButton).hasDestructiveAction = true
        return Foreground.runAlert(alert) == .alertSecondButtonReturn ? .terminateNow : .terminateCancel
    }
}

@MainActor
enum QuitGuard {
    static var keepText: (() -> Bool)?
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
        QuitGuard.keepText = { side.keepAllText() }
    }
}
