import Foundation

/// The typed errors of the tmux launcher and the iTerm attach text. The first four are thrown
/// before any process starts; `commandFailed` and `unexpectedOutput` come from a tmux call.
public enum TmuxError: Error, Equatable, Sendable {
    /// The session name is not `agentic-` followed by `a-z`, `0-9` and `-`.
    case invalidSession(String)
    /// The directory does not exist or is not a directory.
    case directoryNotFound(String)
    /// The tmux binary is missing or not executable (or could not be started).
    case tmuxNotExecutable(String)
    /// A tmux call exited with a status it must not exit with. `step` names the call.
    case commandFailed(step: String, status: Int32, stderr: String)
    /// A tmux call succeeded but printed something the launcher cannot use.
    case unexpectedOutput(step: String, stdout: String)
}

/// The refusals of the task window calls (`TmuxLauncher.openTaskWindow`, `paneNumbers(window:)`).
/// Kept apart from `TmuxError` so the app's message switch over `TmuxError` is unchanged. Each is
/// thrown before any process starts.
public enum TaskWindowError: Error, Equatable, Sendable {
    /// The window id is not `@` followed by digits.
    case invalidWindow(String)
    /// The environment name is not `[A-Z_][A-Z0-9_]*`.
    case invalidEnvironmentName(String)
    /// The environment value (named by its key) or the command contains a line break or NUL.
    case unsafeText(String)
}
