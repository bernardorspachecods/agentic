import Foundation

/// What a board card can do. The app names each action; the rules below say which a card offers.
public enum BoardAction: Hashable, Sendable {
    case start
    case showWindow
    case markDone
    case delete
}

/// The five columns of the board, named by what they hold. The window maps each of its columns to one of these.
public enum BoardColumnKind: Hashable, CaseIterable, Sendable {
    case todo
    case working
    case review
    case failed
    case done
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
            case .working, .review: return [.showWindow, .markDone]
            // `bkf` refuses `done` from failed, so Mark Done is not offered; a relaunch is.
            case .failed: return [.start, .showWindow, .delete]
            }
        }
    }

    /// The button the card shows; nil when it shows none.
    public static func primary(for item: BoardItem) -> BoardAction? {
        switch item {
        case .backlog: return .start
        case .task(let task):
            switch task.status {
            case .todo, .failed: return .start
            case .working, .review: return .showWindow
            case .done: return nil
            }
        }
    }

    /// The action a drop of `item` on `column` runs; nil when the drop is refused. A to-do, backlog entry or
    /// failed task dropped on "Working" starts, and a working or to-be-merged task dropped on "Done" is marked
    /// done. The action must be one `all(for:)` offers, so a drop never does what the menu would not.
    public static func dropAction(for item: BoardItem, onColumn column: BoardColumnKind) -> BoardAction? {
        let action: BoardAction
        switch column {
        case .working: action = .start
        case .done: action = .markDone
        case .todo, .review, .failed: return nil
        }
        return all(for: item).contains(action) ? action : nil
    }

    /// The action a drop on the trash zone, or the Delete key on a selected card, runs: `.delete` when the card
    /// offers it, nil otherwise. Deletion always goes through the confirm alert.
    public static func deleteAction(for item: BoardItem) -> BoardAction? {
        all(for: item).contains(.delete) ? .delete : nil
    }
}
