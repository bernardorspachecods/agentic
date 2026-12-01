import Foundation

public enum BoardAction: Hashable, Sendable {
    case start
    case showWindow
    case delete
    case enterMerge
    case leaveMerge
}

public enum BoardActions {
    public static func all(for item: BoardItem) -> [BoardAction] {
        switch item {
        case .backlog: return [.start]
        case .task(let task):
            let hasWindow = windowID(for: task) != nil
            switch task.status {
            case .todo: return [.start, .delete]
            case .working: return hasWindow ? actions([.showWindow], enter: offersEnterMerge(task)) : []
            case .review: return hasWindow ? actions([.showWindow], enter: offersEnterMerge(task)) : []
            case .toMerge:
                guard hasWindow else { return [.leaveMerge] }
                return actions([.showWindow], enter: offersEnterMerge(task)) + [.leaveMerge]
            case .failed: return hasWindow ? [.start, .showWindow, .delete] : [.start, .delete]
            case .done, .ended: return []
            }
        }
    }

    public static func menu(for item: BoardItem) -> [BoardAction] {
        let primaryAction = primary(for: item)
        return all(for: item).filter { $0 != primaryAction }
    }

    public static func primary(for item: BoardItem) -> BoardAction? {
        switch item {
        case .backlog: return .start
        case .task(let task):
            switch task.status {
            case .todo, .failed: return .start
            case .working, .toMerge, .review: return windowID(for: task) == nil ? nil : .showWindow
            case .done, .ended: return nil
            }
        }
    }

    public static func windowID(for task: BkfTask) -> String? {
        guard let window = task.session?.tmuxWindow, !window.isEmpty else { return nil }
        return window
    }

    public static func dropAction(for item: BoardItem, onColumn column: BoardColumnKind) -> BoardAction? {
        let action: BoardAction
        switch column {
        case .working: action = .start
        case .toMerge: action = .enterMerge
        case .todo: return nil
        }
        return all(for: item).contains(action) ? action : nil
    }

    public static func isDraggable(_ item: BoardItem, inColumn column: BoardColumnKind) -> Bool {
        guard cardColumn(of: item) == column else { return false }
        switch column {
        case .todo:
            return dropAction(for: item, onColumn: .working) != nil || deleteAction(for: item) != nil
        case .working:
            return dropAction(for: item, onColumn: .toMerge) != nil
        case .toMerge: return false
        }
    }

    static func cardColumn(of item: BoardItem) -> BoardColumnKind? {
        switch item {
        case .backlog: .todo
        case .task(let task): BoardColumns.column(for: task)
        }
    }

    private static func actions(_ leading: [BoardAction], enter: Bool) -> [BoardAction] {
        enter ? leading + [.enterMerge] : leading
    }

    public static func offersEnterMerge(_ task: BkfTask) -> Bool {
        guard windowID(for: task) != nil else { return false }
        switch task.status {
        case .working, .review: return true
        case .toMerge: return isMergeFailed(task)
        case .todo, .failed, .done, .ended: return false
        }
    }

    static func isMergeFailed(_ task: BkfTask) -> Bool {
        task.attention?.reason == .mergeFailed
    }

    public static func deleteAction(for item: BoardItem) -> BoardAction? {
        all(for: item).contains(.delete) ? .delete : nil
    }
}
