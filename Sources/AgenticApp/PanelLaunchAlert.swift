import AppKit
import Observation

/// Shows a launch error that began in the menu bar panel as a native alert. The panel closes when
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
            _ = repos.errorMessage
            _ = repos.errorIsFromPanel
        } onChange: { [weak self] in
            Task { @MainActor in
                self?.presentIfFromPanel()
                self?.watch()
            }
        }
    }

    private func presentIfFromPanel() {
        guard repos.errorIsFromPanel, let message = repos.errorMessage else { return }
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = Strings.errorTitle
        alert.informativeText = message
        alert.addButton(withTitle: Strings.okButton)
        NSApplication.shared.activate()
        alert.runModal()
        repos.acknowledgePanelError()
    }
}
