import AgenticCore
import AppKit
import Observation

/// Shows a launch error as a native alert. A launch starts in the menu bar panel, which closes when
/// its action is chosen, so the error cannot be shown there, and the alert needs no main window.
/// It watches `ReposModel` for the change and is created once, at app level.
@MainActor
final class PanelLaunchAlert {
    private let repos: ReposModel

    init(repos: ReposModel) {
        self.repos = repos
        watch()
    }

    /// Arms one observation of the message. The alert runs after the change is complete, the message
    /// is cleared once the alert is dismissed, and the observation is armed again after that.
    private func watch() {
        withObservationTracking {
            _ = repos.launchError
        } onChange: { [weak self] in
            Task { @MainActor in
                self?.presentLaunchError()
                self?.watch()
            }
        }
    }

    private func presentLaunchError() {
        guard let message = repos.launchError else { return }
        // The agent test copy runs no modal alert: it would wait on the owner's screen. It prints the message instead.
        guard BuildChannel.current.takesForeground else {
            print("agent-test launch error: \(message)")
            repos.acknowledgeLaunchError()
            return
        }
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = Strings.errorTitle
        alert.informativeText = message
        alert.addButton(withTitle: Strings.okButton)
        Foreground.runAlert(alert)
        repos.acknowledgeLaunchError()
    }
}
