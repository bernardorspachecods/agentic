import Foundation

public struct LiveTmuxWindow: Equatable, Sendable {
    public let id: String
    public let session: String

    public init(id: String, session: String) {
        self.id = id
        self.session = session
    }
}

public enum BoardLiveTasks {
    public static func needsWindowCheck(_ tasks: [BkfTask]) -> Bool {
        tasks.contains { isChecked($0) && BoardActions.windowID(for: $0) != nil }
    }

    public static func listed(_ tasks: [BkfTask], windows: [LiveTmuxWindow]) -> [BkfTask] {
        let alive = tasks.filter { task in
            guard isChecked(task) else { return true }
            guard let window = BoardActions.windowID(for: task) else { return false }
            return windows.contains { live in
                live.id == window && (task.session?.tmuxSession).map { $0 == live.session } ?? true
            }
        }
        return onePerWindow(alive)
    }

    private static func onePerWindow(_ tasks: [BkfTask]) -> [BkfTask] {
        let formatter = ISO8601DateFormatter()
        var protectedWindows = Set<String>()
        var newest: [String: BkfTask] = [:]
        for task in tasks {
            guard let window = dedupedWindow(task) else { continue }
            if isProtected(task) {
                protectedWindows.insert(window)
                continue
            }
            if let current = newest[window], !precedes(task, current, formatter) { continue }
            newest[window] = task
        }
        return tasks.filter { task in
            guard let window = dedupedWindow(task) else { return true }
            if isProtected(task) { return true }
            return !protectedWindows.contains(window) && newest[window]?.id == task.id
        }
    }

    private static func precedes(_ first: BkfTask, _ second: BkfTask, _ formatter: ISO8601DateFormatter) -> Bool {
        let firstDate = formatter.date(from: first.updated)
        let secondDate = formatter.date(from: second.updated)
        switch (firstDate, secondDate) {
        case let (firstTime?, secondTime?) where firstTime != secondTime:
            return firstTime > secondTime
        case (_?, nil):
            return true
        case (nil, _?):
            return false
        default:
            return first.id < second.id
        }
    }

    private static func dedupedWindow(_ task: BkfTask) -> String? {
        guard isChecked(task), task.kind != .unit else { return nil }
        return BoardActions.windowID(for: task)
    }

    private static func isProtected(_ task: BkfTask) -> Bool {
        task.status == .toMerge || task.attention?.reason == .mergeFailed
    }

    public static func currentWindows(
        for tasks: [BkfTask], tmux: URL?, runner: any ProcessRunning = FoundationProcessRunner()
    ) throws -> [LiveTmuxWindow] {
        guard needsWindowCheck(tasks), let tmux else { return [] }
        return try TmuxLauncher(tmux: tmux, runner: runner).liveWindows()
    }

    private static func isChecked(_ task: BkfTask) -> Bool {
        task.status != .todo && task.status != .failed
    }
}
