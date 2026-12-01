import AgenticCore
import AppKit

@MainActor
enum SelectionMenu {
    static func adding(to menu: NSMenu, choose: @escaping (AddTaskChoice) -> Void) -> NSMenu {
        menu.insertItem(ClosureMenuItem(title: Strings.addToBoardMenuItem) { choose(.add) }, at: 0)
        menu.insertItem(ClosureMenuItem(title: Strings.startTaskMenuItem) { choose(.start) }, at: 1)
        menu.insertItem(.separator(), at: 2)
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
