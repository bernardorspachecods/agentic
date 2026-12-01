import AgenticCore
import AppKit
import Observation

@MainActor
final class PanelLaunchAlert {
    private let repos: ReposModel

    init(repos: ReposModel) {
        self.repos = repos
        watch()
    }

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
