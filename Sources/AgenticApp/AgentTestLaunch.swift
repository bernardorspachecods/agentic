import AgenticCore
import Foundation

/// The launch argument of the agent test copy. `scripts/agent-test-app.sh --new-task` opens the "New Task…"
/// panel shortly after launch, through the same `show()` the menu bar row calls, so an agent can check the
/// panel in the background. Only the agent test copy reads it; the real app ignores the argument.
@MainActor
enum AgentTestLaunch {
    static let newTaskArgument = "--new-task"

    static func openNewTaskPanelIfRequested(_ panel: NewTaskPanelController) {
        guard !BuildChannel.current.takesForeground, CommandLine.arguments.contains(newTaskArgument) else { return }
        Task {
            try? await Task.sleep(for: .seconds(1))
            panel.show()
        }
    }
}
