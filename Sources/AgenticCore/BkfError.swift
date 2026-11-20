import Foundation

/// The typed errors of running `bkf`. Each one is thrown before or after the process, never by
/// a half-written value: a refused or failed command changes nothing the app reads.
public enum BkfError: Error, Equatable, Sendable {
    /// No runnable `bkf` was found, or it could not be started. Nothing was run.
    case notInstalled
    /// `bkf` refused the command (exit 1). The associated text is its standard error line without
    /// the `bkf task: ` or `bkf launch: ` prefix.
    case refused(String)
    /// `bkf` rejected the command line (exit 2), with its standard error line; or the client refused a
    /// task id that is empty or starts with a dash, or a message that starts with a dash, before any process ran.
    case usage(String)
    /// The output could not be read as the contract describes, or the exit status is unknown.
    case badOutput(String)
    /// The listing or a task has a schema number other than 1.
    case unsupportedSchema(Int)
    /// The command did not finish in time and was terminated.
    case timedOut
}
