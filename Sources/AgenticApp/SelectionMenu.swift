import AgenticCore
import AppKit

@MainActor
enum SelectionMenu {
    static func adding(to menu: NSMenu, choose: @escaping (AddTaskChoice) -> Void) -> NSMenu {
        menu.insertItem(ClosureMenuItem(title: Strings.openClaudeMenuItem) { choose(.start) }, at: 0)
        menu.insertItem(.separator(), at: 1)
        return menu
    }
}

@MainActor
final class ClosureMenuItem: NSMenuItem {
    private let handler: () -> Void

    init(title: String, handler: @escaping () -> Void) {
        self.handler = handler
        super.init(title: title, action: #selector(run), keyEquivalent: "")
        target = self
    }

    required init(coder: NSCoder) {
        fatalError("ClosureMenuItem is created in code only")
    }

    @objc private func run() {
        handler()
    }
}
