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
}
