import AgenticCore
import AppKit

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

    static func pasteIntoPanelOnRequest() {
        guard !BuildChannel.current.takesForeground else { return }
        DistributedNotificationCenter.default().addObserver(forName: pasteNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated {
                pasteIntoPanel()
            }
        }
    }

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
