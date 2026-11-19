import Foundation

/// The status changes of a task. Pure: no file is touched; `TaskStore.update` writes the result.
public extension TaskCard {
    /// `todo` to `working`. Sets the run's details; any argument may be nil.
    mutating func start(
        implementer: String? = nil, model: String? = nil, effort: String? = nil, reviewer: String? = nil,
        worktree: String? = nil, branch: String? = nil, tmuxWindow: String? = nil
    ) throws {
        guard status == .todo else { throw TaskError.invalidTransition(from: status, to: .working) }
        status = .working
        self.implementer = implementer
        self.model = model
        self.effort = effort
        self.reviewer = reviewer
        self.worktree = worktree
        self.branch = branch
        self.tmuxWindow = tmuxWindow
    }

    /// `working` or `review` to `review`. Calling it again on a task in review refreshes the values.
    mutating func markReady(branch: String? = nil, head: String? = nil, note: String? = nil) throws {
        guard status == .working || status == .review else {
            throw TaskError.invalidTransition(from: status, to: .review)
        }
        status = .review
        self.branch = branch
        self.head = head
        readyNote = note
    }

    /// `working` or `review` to `done`.
    mutating func markDone() throws {
        guard status == .working || status == .review else {
            throw TaskError.invalidTransition(from: status, to: .done)
        }
        status = .done
    }
}
