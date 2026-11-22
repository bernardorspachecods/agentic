import Foundation

/// What a board card can do. The app names each action; the rules below say which a card offers.
public enum BoardAction: Hashable, Sendable {
    case start
    case showWindow
    case delete
    /// Moves a working task into To be merged: `bkf merge enter`, then the owner's message is typed into its window.
    case enterMerge
    /// Takes a task out of To be merged: `bkf merge leave`.
    case leaveMerge
}

/// The actions of a card, per kind and status. Pure, so the runner checks every status.
public enum BoardActions {
    /// Every action the card offers, the primary one included, in menu order.
    public static func all(for item: BoardItem) -> [BoardAction] {
        switch item {
        case .backlog: return [.start]
        case .task(let task):
            let hasWindow = windowID(for: task) != nil
            switch task.status {
            case .todo: return [.start, .delete]
            // A card with a window offers Show Window; Add to To be merged only where `offersEnterMerge` says so.
            case .working: return hasWindow ? actions([.showWindow], enter: offersEnterMerge(task)) : []
            case .review: return hasWindow ? actions([.showWindow], enter: offersEnterMerge(task)) : []
            case .toMerge:
                guard hasWindow else { return [.leaveMerge] }
                return actions([.showWindow], enter: offersEnterMerge(task)) + [.leaveMerge]
            // `bkf` relaunches a failed task with Start, so Start is offered with or without a window.
            case .failed: return hasWindow ? [.start, .showWindow, .delete] : [.start, .delete]
            // Legacy: a finished task has no card, so no action is offered for it.
            case .done: return []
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
            case .working, .toMerge, .review: return windowID(for: task) == nil ? nil : .showWindow
            case .done: return nil
            }
        }
    }

    /// The tmux window recorded for the task, when there is one.
    public static func windowID(for task: BkfTask) -> String? {
        guard let window = task.session?.tmuxWindow, !window.isEmpty else { return nil }
        return window
    }

    /// The action a drop of `item` on `column` runs; nil when the drop is refused. A to-do or backlog entry dropped
    /// on "Working" starts. A card dropped on "To be merged" enters the queue, exactly as its menu item does. No
    /// other drop is taken, and the action must be one `all(for:)` offers, so a drop never does what the menu would not.
    public static func dropAction(for item: BoardItem, onColumn column: BoardColumnKind) -> BoardAction? {
        let action: BoardAction
        switch column {
        case .working: action = .start
        case .toMerge: action = .enterMerge
        case .todo, .needsYou: return nil
        }
        return all(for: item).contains(action) ? action : nil
    }

    /// True when a card of `item` in `column` may start a drag. A To-do card drags to Working (start) or to the trash
    /// zone (delete). A Needs you card, or an officially idle Claude card in Working, may drag to To be merged when
    /// its menu offers entering the queue (`dropAction`). Failed cards and cards already in To be merged never drag.
    public static func isDraggable(_ item: BoardItem, inColumn column: BoardColumnKind) -> Bool {
        // A card drags only in the column it sits in: a failed or Working card in Needs you or Working is not a drag.
        guard cardColumn(of: item) == column else { return false }
        switch column {
        case .todo:
            return dropAction(for: item, onColumn: .working) != nil || deleteAction(for: item) != nil
        case .needsYou:
            return dropAction(for: item, onColumn: .toMerge) != nil
        case .working:
            return dropAction(for: item, onColumn: .toMerge) != nil
        case .toMerge: return false
        }
    }

    /// The column a card sits in: a backlog entry is in To-do, and a task is in the column its status maps to.
    static func cardColumn(of item: BoardItem) -> BoardColumnKind? {
        switch item {
        case .backlog: .todo
        case .task(let task): BoardColumns.column(for: task)
        }
    }

    /// The card's actions with `enter` (Add to To be merged) placed after the given ones when it is offered.
    private static func actions(_ leading: [BoardAction], enter: Bool) -> [BoardAction] {
        enter ? leading + [.enterMerge] : leading
    }

    /// True when the menu and drop offer Add to To be merged. Needs you keeps its existing rules; an officially idle
    /// Claude task in Working may also enter so its finished turn can continue through the merge workflow.
    public static func offersEnterMerge(_ task: BkfTask) -> Bool {
        guard windowID(for: task) != nil, task.status != .failed else { return false }
        if task.status == .working, task.observedClaudeStatus == .idle { return true }
        guard BoardColumns.column(for: task) == .needsYou else { return false }
        return task.status == .toMerge ? isMergeFailed(task) : true
    }

    /// True when the task's merge failed, so it sits in Needs you and may enter the queue again.
    static func isMergeFailed(_ task: BkfTask) -> Bool {
        task.attention?.reason == .mergeFailed
    }

    /// The action a drop on the trash zone, or the Delete key on a selected card, runs: `.delete` when the card
    /// offers it, nil otherwise. Deletion always goes through the confirm alert.
    public static func deleteAction(for item: BoardItem) -> BoardAction? {
        all(for: item).contains(.delete) ? .delete : nil
    }
}
