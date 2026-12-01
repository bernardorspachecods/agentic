import Foundation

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

public struct ProcessTimedOut: Error, Equatable, Sendable {
    public init() {}
}

public protocol ProcessRunning: Sendable {
    func run(_ executable: URL, arguments: [String], environment: [String: String]) throws -> ProcessResult

    func run(_ executable: URL, arguments: [String], environment: [String: String], timeout: TimeInterval?) throws -> ProcessResult
}

extension ProcessRunning {
    public func run(_ executable: URL, arguments: [String], environment: [String: String], timeout: TimeInterval?) throws -> ProcessResult {
        try run(executable, arguments: arguments, environment: environment)
    }
}

public struct FoundationProcessRunner: ProcessRunning {
    static let terminationGrace: TimeInterval = 2

    public init() {}

    public func run(_ executable: URL, arguments: [String], environment: [String: String]) throws -> ProcessResult {
        try run(executable, arguments: arguments, environment: environment, timeout: nil)
    }

    public func run(_ executable: URL, arguments: [String], environment: [String: String], timeout: TimeInterval?) throws -> ProcessResult {
        try run(executable, arguments: arguments, environment: environment, input: nil, stop: nil, timeout: timeout)
    }

    func run(
        _ executable: URL, arguments: [String], environment: [String: String],
        input: Data?, stop: ProcessStop?, timeout: TimeInterval?
    ) throws -> ProcessResult {
        let process = Process()
        let stdin = input.map { (data: $0, pipe: Pipe()) }
        let stdout = Pipe()
        let stderr = Pipe()
        process.executableURL = executable
        process.arguments = arguments
        process.environment = environment
        if let stdin {
            process.standardInput = stdin.pipe
        } else {
            process.standardInput = FileHandle.nullDevice
        }
        process.standardOutput = stdout
        process.standardError = stderr
        let exited = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in exited.signal() }
        let outBox = DataBox()
        let errBox = DataBox()
        let readers = DispatchGroup()
        if stop?.isRequested == true { throw CancellationError() }
        try process.run()
        stop?.started(process)
        if let stdin { ProcessInput.write(stdin.data, to: stdin.pipe) }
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
        if stop?.isRequested == true { throw CancellationError() }
        readers.wait()
        return ProcessResult(
            status: process.terminationStatus,
            stdout: String(decoding: outBox.data, as: UTF8.self),
            stderr: String(decoding: errBox.data, as: UTF8.self)
        )
    }
}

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
