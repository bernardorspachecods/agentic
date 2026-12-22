import AgenticCore
import AppKit

@MainActor
enum PanelLaunchAlert {
    static func present(_ message: String) {
        guard BuildChannel.current.takesForeground else {
            print("agent-test alert: \(message)")
            return
        }
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = Strings.errorTitle
        alert.informativeText = message
        alert.addButton(withTitle: Strings.okButton)
        Foreground.runAlert(alert)
    }
}
