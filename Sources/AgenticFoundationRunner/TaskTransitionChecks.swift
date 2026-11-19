import Foundation
import AgenticCore

/// Every transition: allowed from which statuses, refused from the others, and what it sets.
func taskTransitionChecks() -> [Outcome] {
    typealias Step = (inout TaskCard) throws -> Void
    let start: Step = { try $0.start(implementer: "ana", branch: "feature/x") }
    let ready: Step = { try $0.markReady(branch: "feature/x", head: "abc", note: "looks good") }
    let done: Step = { try $0.markDone() }
    let table: [(label: String, target: TaskStatus, allowed: Set<TaskStatus>, step: Step)] = [
        ("start", .working, [.todo], start),
        ("markReady", .review, [.working, .review], ready),
        ("markDone", .done, [.working, .review], done),
    ]
    var outcomes = [Outcome]()
    for row in table {
        for from in TaskStatus.allCases {
            let name = "\(row.label) from \(from.rawValue)"
            let original = card(status: from)
            var task = original
            var thrown: TaskError?
            do {
                try row.step(&task)
            } catch let error as TaskError {
                thrown = error
            } catch {
                thrown = nil
            }
            if row.allowed.contains(from) {
                outcomes.append(expectEqual("\(name) is allowed and moves to \(row.target.rawValue)",
                                            task.status, row.target))
            } else {
                outcomes.append(expect("\(name) is refused with invalidTransition",
                                       thrown == .invalidTransition(from: from, to: row.target),
                                       "threw \(String(describing: thrown))"))
                outcomes.append(expectEqual("\(name) leaves the card unchanged", task, original))
            }
        }
    }
    outcomes += setsChecks()
    return outcomes
}

/// A task in the given status with no run details.
private func card(status: TaskStatus) -> TaskCard {
    TaskCard(id: "t20261119-143200-ab12", repoID: "r", title: "T", status: status,
             created: Date(timeIntervalSince1970: 0), updated: Date(timeIntervalSince1970: 0))
}

/// What each allowed transition sets, and what it leaves alone.
private func setsChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    var task = card(status: .todo)
    try? task.start(implementer: "ana", model: "m", effort: "high", reviewer: nil, worktree: "/w", branch: "b", tmuxWindow: "@1")
    outcomes.append(expectEqual("start sets the run details from its arguments",
                                [task.implementer, task.model, task.effort, task.reviewer, task.worktree, task.branch, task.tmuxWindow],
                                ["ana", "m", "high", nil, "/w", "b", "@1"]))
    try? task.markReady(branch: "b2", head: "h1", note: "first")
    outcomes.append(expectEqual("markReady sets branch, head and the ready note",
                                [task.status.rawValue, task.branch, task.head, task.readyNote].map { $0 ?? "nil" },
                                ["review", "b2", "h1", "first"]))
    outcomes.append(expectEqual("markReady leaves the run details", task.implementer, "ana"))
    try? task.markReady(branch: "b3", head: nil, note: nil)
    outcomes.append(expectEqual("markReady again refreshes the values",
                                [task.status.rawValue, task.branch ?? "nil", task.head ?? "nil", task.readyNote ?? "nil"],
                                ["review", "b3", "nil", "nil"]))
    try? task.markDone()
    outcomes.append(expectEqual("markDone keeps the branch and the run details",
                                [task.status.rawValue, task.branch ?? "nil", task.implementer ?? "nil"],
                                ["done", "b3", "ana"]))
    return outcomes
}
