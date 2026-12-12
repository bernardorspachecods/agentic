import Foundation

public enum TmuxError: Error, Equatable, Sendable {
    case invalidSession(String)
    case tmuxNotExecutable(String)
    case commandFailed(step: String, status: Int32, stderr: String)
    case unexpectedOutput(step: String, stdout: String)
}

