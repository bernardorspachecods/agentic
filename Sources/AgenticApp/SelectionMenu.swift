import AgenticCore
import AppKit

/// The two items a note's or Daily's selection gets at the top of its right-click menu: "Add to Board…" and
/// "Start Task…", then a separator. Each runs `choose` with its choice; the editor passes the selected text.
@MainActor
enum SelectionMenu {
    static func adding(to menu: NSMenu, choose: @escaping (AddTaskChoice) -> Void) -> NSMenu {
        menu.insertItem(ClosureMenuItem(title: Strings.addToBoardMenuItem) { choose(.add) }, at: 0)
        menu.insertItem(ClosureMenuItem(title: Strings.startTaskMenuItem) { choose(.start) }, at: 1)
        menu.insertItem(.separator(), at: 2)
        return menu
    }
}

/// A menu item that runs its closure. It is its own target, so the menu, which owns the item, keeps it alive.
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
