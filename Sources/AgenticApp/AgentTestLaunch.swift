import AgenticCore
import AppKit

/// The launch argument of the agent test copy. `scripts/agent-test-app.sh --new-task` opens the New To-do
/// panel on its Task choice shortly after launch, through the same `show(choice:repoID:)` the menu bar's Start Task
/// button calls, so an agent can check the panel in the background. The test copy also pastes into the panel's
/// focused field when it receives the distributed notification `pasteNotification`, through the field's own
/// `paste(_:)`, since a background app gets no Cmd+V and its menu's Paste goes to no window. Only the agent test
/// copy does either; the real app ignores both.
@MainActor
enum AgentTestLaunch {
    static let newTaskArgument = "--new-task"
    static let pasteNotification = Notification.Name("com.bernardopacheco.agentic.agenttest.paste")

    static func openNewTaskPanelIfRequested(_ panel: NewTaskPanelController) {
        guard !BuildChannel.current.takesForeground, CommandLine.arguments.contains(newTaskArgument) else { return }
        Task {
            try? await Task.sleep(for: .seconds(1))
            panel.show(choice: .start)
        }
    }

    /// In the test copy, a `pasteNotification` sends Paste to the first responder of the New To-do panel.
    static func pasteIntoPanelOnRequest() {
        guard !BuildChannel.current.takesForeground else { return }
        DistributedNotificationCenter.default().addObserver(forName: pasteNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated {
                pasteIntoPanel()
            }
        }
    }

    /// Pastes as Edit > Paste does: the field must first enable the menu's Paste item, then gets `paste(_:)`. A
    /// disabled Paste is printed, so a check sees it instead of a paste that the menu would never send.
    private static func pasteIntoPanel() {
        let paste = #selector(NSText.paste(_:))
        guard let responder = NSApp.windows.first(where: { $0 is NewTaskPanel })?.firstResponder,
              let item = NSApp.mainMenu?.items.lazy.compactMap({ $0.submenu?.items.first { $0.action == paste } }).first
        else {
            print("agent-test paste: no field or no Paste menu item")
            return
        }
        guard (responder as? NSUserInterfaceValidations)?.validateUserInterfaceItem(item) ?? true else {
            print("agent-test paste: Paste is disabled")
            return
        }
        _ = responder.tryToPerform(paste, with: nil)
    }
}
