// The board does not use this file since the board dropped its waiting column; see docs/behavior/board.md, "Dormant: Claude live status".
import Foundation


/// Applies recognized live Claude states to display copies of tasks. Workflow status and non-hook attention remain
/// sourced from BKF; only the hook's known prompt notes are replaced by an official observation.
public enum ClaudeBoardOverlay {
    public static let waitingNote = "Claude Code is waiting for your input"
    public static let idleDetail = "Claude Code is idle and ready for your next prompt"
    private static let hookNotes: Set<String> = [
        "waiting for your reply", "waiting for your approval", "waiting for your answer",
    ]

    public static func statesByTaskID(_ tasks: [BkfTask], statuses: [String: ClaudeSessionStatus]) -> [String: ClaudeSessionStatus] {
        let counts = Dictionary(grouping: tasks.compactMap { sessionKey($0.session?.claudeSessionId) }, by: { $0 })
        let idCounts = Dictionary(grouping: tasks.map(\.id), by: { $0 })
        var result: [String: ClaudeSessionStatus] = [:]
        for task in tasks where task.session?.agent == "claude" {
            guard idCounts[task.id]?.count == 1, let key = sessionKey(task.session?.claudeSessionId),
                  counts[key]?.count == 1, let state = statuses[key] else { continue }
            result[task.id] = state
        }
        return result
    }

    public static func apply(_ tasks: [BkfTask], statesByTaskID: [String: ClaudeSessionStatus]) -> [BkfTask] {
        tasks.map { task in
            guard task.status == .working, task.session?.agent == "claude" else { return task }
            let attention = task.attention
            let hookMark = attention?.reason == .prompt && attention?.note.map(hookNotes.contains) == true
            let state = statesByTaskID[task.id]
            let officialWait = state == .waiting && (attention == nil || hookMark)
            let nextAttention: BkfAttention?
            if officialWait {
                nextAttention = BkfAttention(reason: .prompt, since: attention?.since ?? task.updated, note: waitingNote)
            } else if hookMark {
                nextAttention = nil
            } else {
                nextAttention = attention
            }
            guard hookMark || officialWait || task.observedClaudeStatus != state else { return task }
            return task.showing(attention: nextAttention, claudeStatus: state)
        }
    }

    /// Idle is informational only; it never means that a BKF task has completed.
    public static func isIdle(_ task: BkfTask, statesByTaskID: [String: ClaudeSessionStatus]) -> Bool {
        task.status == .working && task.session?.agent == "claude" && statesByTaskID[task.id] == .idle
    }

    public static func sessionKey(_ text: String?) -> String? {
        text.flatMap { UUID(uuidString: $0)?.uuidString.lowercased() }
    }
}
