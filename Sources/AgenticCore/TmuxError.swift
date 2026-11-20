import Foundation

/// The typed errors of the tmux reads and the iTerm attach text. The first two are thrown before any
/// process starts; `commandFailed` and `unexpectedOutput` come from a tmux call.
public enum TmuxError: Error, Equatable, Sendable {
    /// The session name is neither a `bkf` session name nor `agentic-` followed by `a-z`, `0-9` and `-`.
    case invalidSession(String)
    /// The tmux binary is missing or not executable (or could not be started).
    case tmuxNotExecutable(String)
    /// A tmux call exited with a status it must not exit with. `step` names the call.
    case commandFailed(step: String, status: Int32, stderr: String)
    /// A tmux call succeeded but printed something the launcher cannot use.
    case unexpectedOutput(step: String, stdout: String)
}

/// The refusal of the window pane query (`TmuxLauncher.paneNumbers(window:)`). Thrown before any
/// process starts.
public enum TaskWindowError: Error, Equatable, Sendable {
    /// The window id is not `@` followed by digits.
    case invalidWindow(String)
}
