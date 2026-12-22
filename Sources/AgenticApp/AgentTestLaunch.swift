import AgenticCore
import AppKit
import SwiftUI

@MainActor
enum AgentTestLaunch {
    static let newTaskArgument = "--new-task"
    static let menuPanelArgument = "--menu-panel"
    static let sidePanelArgument = "--side-panel"
    static let pasteNotification = Notification.Name("com.bernardopacheco.agentic.agenttest.paste")

    static func openNewTaskPanelIfRequested(_ panel: NewTaskPanelController) {
        let arguments = CommandLine.arguments
        guard !BuildChannel.current.takesForeground, let index = arguments.firstIndex(of: newTaskArgument) else { return }
        let choice = arguments.dropFirst(index + 1).first.flatMap(AddTaskChoice.init(rawValue:)) ?? .start
        Task {
            try? await Task.sleep(for: .seconds(1))
            panel.show(choice: choice)
        }
    }

    static func openSidePanelIfRequested(_ controller: SidePanelController) {
        guard !BuildChannel.current.takesForeground, CommandLine.arguments.contains(sidePanelArgument) else { return }
        Task {
            try? await Task.sleep(for: .seconds(1))
            controller.openPinnedForTest()
        }
    }

    static func showMenuPanelIfRequested(_ panel: MenuBarPanel) {
        guard !BuildChannel.current.takesForeground, CommandLine.arguments.contains(menuPanelArgument) else { return }
        Task {
            try? await Task.sleep(for: .seconds(1))
            let window = NSWindow(contentViewController: NSHostingController(rootView: panel))
            window.title = Strings.menuBarLabel
            window.collectionBehavior.insert(.canJoinAllSpaces)
            window.isReleasedWhenClosed = false
            window.orderBack(nil)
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
