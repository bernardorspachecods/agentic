import Foundation

/// Runs one executable with bytes on its standard input. This is the seam that lets checks record a call
/// without starting it. Cancelling the task stops the child.
public protocol InputProcessRunning: Sendable {
    /// - Throws: `ProcessTimedOut` when `timeout` seconds pass first, `CancellationError` when the task is cancelled.
    func run(
        _ executable: URL, arguments: [String], environment: [String: String], input: Data, timeout: TimeInterval
    ) async throws -> ProcessResult
}

extension FoundationProcessRunner: InputProcessRunning {
    /// The blocking run happens on a Dispatch thread, so it never holds one of Swift's cooperative threads.
    public func run(
        _ executable: URL, arguments: [String], environment: [String: String], input: Data, timeout: TimeInterval
    ) async throws -> ProcessResult {
        let stop = ProcessStop()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                DispatchQueue.global().async {
                    continuation.resume(with: Result {
                        try run(
                            executable, arguments: arguments, environment: environment,
                            input: input, stop: stop, timeout: timeout
                        )
                    })
                }
            }
        } onCancel: {
            stop.request()
        }
    }
}

/// Stops one child from another thread. SIGINT, because it is the interruption a command documents (Ctrl-C),
/// then SIGKILL when the child is still there after the grace period. A request before the start counts too.
final class ProcessStop: @unchecked Sendable {
    private let lock = NSLock()
    private var process: Process?
    private var requested = false

    var isRequested: Bool {
        lock.withLock { requested }
    }

    func started(_ process: Process) {
        let alreadyRequested = lock.withLock {
            self.process = process
            return requested
        }
        if alreadyRequested { Self.interrupt(process) }
    }

    func request() {
        let running = lock.withLock {
            requested = true
            return process
        }
        if let running { Self.interrupt(running) }
    }

    private static func interrupt(_ process: Process) {
        process.interrupt()
        DispatchQueue.global().asyncAfter(deadline: .now() + FoundationProcessRunner.terminationGrace) {
            if process.isRunning { kill(process.processIdentifier, SIGKILL) }
        }
    }
}

/// Writes `input` to a child's standard input in the background, then closes it.
enum ProcessInput {
    static func write(_ input: Data, to pipe: Pipe) {
        let handle = pipe.fileHandleForWriting
        // A child that exits without reading must not kill the app with SIGPIPE.
        _ = fcntl(handle.fileDescriptor, F_SETNOSIGPIPE, 1)
        DispatchQueue.global().async {
            try? handle.write(contentsOf: input)
            try? handle.close()
        }
    }
}
