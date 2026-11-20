import Foundation

/// How the agent is told to work on a task: the prompt-prefix modes of the `bkf` agent hooks.
/// `g:` (work in a separate worktree) is not offered: a started task already has its own worktree.
public enum TaskMode: String, CaseIterable, Equatable, Sendable {
    /// No prefix: the agent decides.
    case free
    /// `w:` implement right away.
    case implement
    /// `t:` talk only; the hook blocks mutating tools.
    case talk

    /// The text put at the start of the prompt; empty for `free`.
    public var promptPrefix: String {
        switch self {
        case .free: ""
        case .implement: "w: "
        case .talk: "t: "
        }
    }
}
