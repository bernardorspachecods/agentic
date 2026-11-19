import Foundation

/// The result of one process run: exit status and both output streams as text.
public struct ProcessResult: Equatable, Sendable {
    public let status: Int32
    public let stdout: String
    public let stderr: String

    public init(status: Int32, stdout: String, stderr: String) {
        self.status = status
        self.stdout = stdout
        self.stderr = stderr
    }
}

/// Thrown when a run with a timeout expired. The child process was terminated before this is thrown.
public struct ProcessTimedOut: Error, Equatable, Sendable {
    public init() {}
}

/// Runs one executable with an argument array and an explicit environment. This is the seam
/// that lets checks record the calls `TmuxLauncher` and `CodexBarUsage` make without starting them.
public protocol ProcessRunning: Sendable {
    func run(_ executable: URL, arguments: [String], environment: [String: String]) throws -> ProcessResult

    /// The same run, but terminated and throwing `ProcessTimedOut` when `timeout` seconds pass first.
    /// A nil timeout waits for the process. Fakes that do not model time ignore the timeout.
    func run(_ executable: URL, arguments: [String], environment: [String: String], timeout: TimeInterval?) throws -> ProcessResult
}

extension ProcessRunning {
    public func run(_ executable: URL, arguments: [String], environment: [String: String], timeout: TimeInterval?) throws -> ProcessResult {
        try run(executable, arguments: arguments, environment: environment)
    }
}

/// The real runner: `Foundation.Process` with an argument array. No shell is involved.
public struct FoundationProcessRunner: ProcessRunning {
    /// Seconds a child gets to obey SIGTERM after a timeout before it is sent SIGKILL.
    static let terminationGrace: TimeInterval = 2

    public init() {}

    public func run(_ executable: URL, arguments: [String], environment: [String: String]) throws -> ProcessResult {
        try run(executable, arguments: arguments, environment: environment, timeout: nil)
    }

    /// Both pipes are read in the background while the process runs, so a large output cannot stall
    /// the child. On timeout the child is sent SIGTERM, then SIGKILL if it is still running after a short grace period, and `ProcessTimedOut` is thrown.
    public func run(_ executable: URL, arguments: [String], environment: [String: String], timeout: TimeInterval?) throws -> ProcessResult {
        let process = Process()
        let stdout = Pipe()
        let stderr = Pipe()
        process.executableURL = executable
        process.arguments = arguments
        process.environment = environment
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = stdout
        process.standardError = stderr
        let exited = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in exited.signal() }
        let outBox = DataBox()
        let errBox = DataBox()
        let readers = DispatchGroup()
        try process.run()
        outBox.read(stdout.fileHandleForReading, group: readers)
        errBox.read(stderr.fileHandleForReading, group: readers)

        if let timeout, exited.wait(timeout: .now() + timeout) == .timedOut {
            process.terminate()
            if exited.wait(timeout: .now() + Self.terminationGrace) == .timedOut {
                kill(process.processIdentifier, SIGKILL)
                exited.wait()
            }
            throw ProcessTimedOut()
        }
        if timeout == nil {
            exited.wait()
        }
        readers.wait()
        return ProcessResult(
            status: process.terminationStatus,
            stdout: String(decoding: outBox.data, as: UTF8.self),
            stderr: String(decoding: errBox.data, as: UTF8.self)
        )
    }
}

/// Collects one pipe's bytes on a background thread. `data` is read only after `readers` is waited on.
private final class DataBox: @unchecked Sendable {
    private(set) var data = Data()

    func read(_ handle: FileHandle, group: DispatchGroup) {
        group.enter()
        DispatchQueue.global().async {
            self.data = handle.readDataToEndOfFile()
            group.leave()
        }
    }
}
