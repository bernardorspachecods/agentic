import Foundation

public protocol InputProcessRunning: Sendable {
    func run(
        _ executable: URL, arguments: [String], environment: [String: String], input: Data, timeout: TimeInterval
    ) async throws -> ProcessResult
}

extension FoundationProcessRunner: InputProcessRunning {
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

enum ProcessInput {
    static func write(_ input: Data, to pipe: Pipe) {
        let handle = pipe.fileHandleForWriting
        _ = fcntl(handle.fileDescriptor, F_SETNOSIGPIPE, 1)
        DispatchQueue.global().async {
            try? handle.write(contentsOf: input)
            try? handle.close()
        }
    }
}
