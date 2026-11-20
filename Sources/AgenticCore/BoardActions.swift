import Foundation

/// What a board card can do. The app names each action; the rules below say which a card offers.
public enum BoardAction: Hashable, Sendable {
    case start
    case showWindow
    case markDone
    case delete
}

/// The actions of a card, per kind and status. Pure, so the runner checks every status.
public enum BoardActions {
    /// Every action the card offers, the primary one included, in menu order.
    public static func all(for item: BoardItem) -> [BoardAction] {
        switch item {
        case .backlog: return [.start]
        case .task(let task):
            switch task.status {
            case .todo: return [.start, .delete]
            case .done: return [.delete]
            // Mark Done is offered only for review: the agent of a working task is still running.
            case .working:
                return windowID(for: task) == nil ? [] : [.showWindow]
            case .review:
                return windowID(for: task) == nil ? [.markDone] : [.showWindow, .markDone]
            // `bkf` refuses `done` from failed, so Mark Done is not offered; a relaunch is.
            case .failed:
                return windowID(for: task) == nil ? [.start, .delete] : [.start, .showWindow, .delete]
            }
        }
    }

    /// The actions the card's menu lists: every action but the primary one, which the card shows as its button.
    /// Empty for a backlog entry, so the card shows no menu button.
    public static func menu(for item: BoardItem) -> [BoardAction] {
        let primaryAction = primary(for: item)
        return all(for: item).filter { $0 != primaryAction }
    }

    /// The button the card shows; nil when it shows none.
    public static func primary(for item: BoardItem) -> BoardAction? {
        switch item {
        case .backlog: return .start
        case .task(let task):
            switch task.status {
            case .todo, .failed: return .start
            case .working, .review: return windowID(for: task) == nil ? nil : .showWindow
            case .done: return nil
            }
        }
    }

    /// The tmux window recorded for the task, when there is one.
    public static func windowID(for task: BkfTask) -> String? {
        guard let window = task.session?.tmuxWindow, !window.isEmpty else { return nil }
        return window
    }

    /// The action a drop of `item` on `column` runs; nil when the drop is refused. A to-do, backlog entry or
    /// failed task dropped on "Working" starts. No other column takes a drop: "Done" takes none, and Mark Done
    /// stays in the card's menu. The action must be one `all(for:)` offers, so a drop never does what the menu would not.
    public static func dropAction(for item: BoardItem, onColumn column: BoardColumnKind) -> BoardAction? {
        let action: BoardAction
        switch column {
        case .working: action = .start
        case .todo, .needsYou, .done: return nil
        }
        return all(for: item).contains(action) ? action : nil
    }

    /// True when a card of `item` in `column` may start a drag. "Working" and "Needs you" have no drop target, so
    /// their cards never drag. A "To-do" or "Done" card drags only when it has a drop target: a drop on Working
    /// (see `dropAction`) or a drop on the trash zone (see `deleteAction`).
    public static func isDraggable(_ item: BoardItem, inColumn column: BoardColumnKind) -> Bool {
        switch column {
        case .working, .needsYou: return false
        case .todo, .done:
            return BoardColumnKind.allCases.contains { dropAction(for: item, onColumn: $0) != nil }
                || deleteAction(for: item) != nil
        }
    }

    /// The action a drop on the trash zone, or the Delete key on a selected card, runs: `.delete` when the card
    /// offers it, nil otherwise. Deletion always goes through the confirm alert.
    public static func deleteAction(for item: BoardItem) -> BoardAction? {
        all(for: item).contains(.delete) ? .delete : nil
    }
}
