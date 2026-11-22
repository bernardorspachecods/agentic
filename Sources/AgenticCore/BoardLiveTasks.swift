import Foundation

/// A tmux window that exists now: its id (`@12`) and the name of the session it belongs to.
public struct LiveTmuxWindow: Equatable, Sendable {
    public let id: String
    public let session: String

    public init(id: String, session: String) {
        self.id = id
        self.session = session
    }
}

/// The rule that decides which cards the board shows for agent sessions. Three steps, in order:
///
/// 1. Window alive. A task in Working, Needs you or To be merged records the window of its session, and it is a
///    card only while that window exists. A closed window there is a ghost card. A to-do has no session yet, and a
///    failed task keeps its Start whether or not its window exists, so both are always listed.
/// 2. One card per window. Among cards of step 1 that record the same window, the newest wins, with a tie by id.
///    A live Claude match may replace that winner only when the default winner is working. Protected merge cards,
///    failed tasks and units keep their existing exemptions, so the working count stays the same.
/// 3. Keep Awake counts its working tasks from the same result, so it follows both steps.
public enum BoardLiveTasks {
    /// True when some task the rule checks records a window, so the windows must be read. When none does, no tmux
    /// read is needed, because the rule would list the same tasks without one.
    public static func needsWindowCheck(_ tasks: [BkfTask]) -> Bool {
        tasks.contains { isChecked($0) && BoardActions.windowID(for: $0) != nil }
    }

    /// The tasks the board shows, after both steps. A window matches by its id, and by the session name too when the
    /// task records one, so a window id that tmux reused after a server restart in another session does not match.
    /// Listing order is kept.
    public static func listed(
        _ tasks: [BkfTask], windows: [LiveTmuxWindow], preferredClaudeTasks: Set<String> = []
    ) -> [BkfTask] {
        let alive = tasks.filter { task in
            guard isChecked(task) else { return true }
            guard let window = BoardActions.windowID(for: task) else { return false }
            return windows.contains { live in
                live.id == window && (task.session?.tmuxSession).map { $0 == live.session } ?? true
            }
        }
        return onePerWindow(alive, preferredClaudeTasks: preferredClaudeTasks)
    }

    /// Step 2. A window id names one live window, and step 1 has kept only the cards that match it, so the id alone
    /// identifies the cards of a window. Protected cards are all kept, and they hide every unprotected card on their
    /// window. Otherwise the newest unprotected card of the window is kept.
    private static func onePerWindow(_ tasks: [BkfTask], preferredClaudeTasks: Set<String>) -> [BkfTask] {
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
        for task in tasks where preferredClaudeTasks.contains(task.id) && task.status == .working {
            guard let window = dedupedWindow(task), let current = newest[window], current.status == .working,
                  !preferredClaudeTasks.contains(current.id) || precedes(task, current, formatter) else { continue }
            newest[window] = task
        }
        return tasks.filter { task in
            guard let window = dedupedWindow(task) else { return true }
            if isProtected(task) { return true }
            return !protectedWindows.contains(window) && newest[window]?.id == task.id
        }
    }

    /// True when `first` is preferred over `second` on the same window: the more recent `updated` wins, an unreadable
    /// time loses to a readable one, and a tie goes to the smaller id.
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

    /// The window a card competes for in step 2; nil for a card step 2 does not touch.
    private static func dedupedWindow(_ task: BkfTask) -> String? {
        guard isChecked(task), task.kind != .unit else { return nil }
        return BoardActions.windowID(for: task)
    }

    /// A card that step 2 never hides: a to-be-merged card, or one whose merge failed.
    private static func isProtected(_ task: BkfTask) -> Bool {
        task.status == .toMerge || task.attention?.reason == .mergeFailed
    }

    /// The live windows the rule needs, read with one `list-windows` when a checked task records a window. Without
    /// a tmux binary (`tmux` nil) no window exists, so the answer is empty without any read. A failed read throws.
    public static func currentWindows(
        for tasks: [BkfTask], tmux: URL?, runner: any ProcessRunning = FoundationProcessRunner()
    ) throws -> [LiveTmuxWindow] {
        guard needsWindowCheck(tasks), let tmux else { return [] }
        return try TmuxLauncher(tmux: tmux, runner: runner).liveWindows()
    }

    /// True for a task whose card the window rule decides: not a to-do, and not a failed task.
    private static func isChecked(_ task: BkfTask) -> Bool {
        task.status != .todo && task.status != .failed
    }
}
