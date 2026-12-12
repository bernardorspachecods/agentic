import Foundation
import AgenticCore

let bkfSampleLaunchWithWorktree = #"{"session": "agentic-sample", "window": "@4", "worktree": "/Volumes/Sample/wt", "branch": "sample-title", "needs_attach": true}"#
let bkfSampleLaunch = #"{"session": "agentic-sample", "window": "@5", "worktree": null, "branch": null, "needs_attach": false}"#

final class BkfRecorder: ProcessRunning, @unchecked Sendable {
    struct Call: Equatable {
        let executable: URL
        let arguments: [String]
        let environment: [String: String]
        let timeout: TimeInterval?
    }

    private let lock = NSLock()
    private var recorded: [Call] = []
    private let answer: @Sendable ([String]) throws -> ProcessResult

    init(answer: @escaping @Sendable ([String]) throws -> ProcessResult = { _ in ProcessResult(status: 0, stdout: "", stderr: "") }) {
        self.answer = answer
    }

    var calls: [Call] {
        lock.lock()
        defer { lock.unlock() }
        return recorded
    }

    func run(_ executable: URL, arguments: [String], environment: [String: String]) throws -> ProcessResult {
        try run(executable, arguments: arguments, environment: environment, timeout: nil)
    }

    func run(_ executable: URL, arguments: [String], environment: [String: String], timeout: TimeInterval?) throws -> ProcessResult {
        lock.lock()
        recorded.append(Call(executable: executable, arguments: arguments, environment: environment, timeout: timeout))
        lock.unlock()
        return try answer(arguments)
    }
}

final class BkfBox<Value>: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: Value?

    var value: Value? {
        get {
            lock.lock()
            defer { lock.unlock() }
            return stored
        }
        set {
            lock.lock()
            stored = newValue
            lock.unlock()
        }
    }
}

func bkfTestClient(_ runner: BkfRecorder, timeout: TimeInterval = 20) -> BkfClient {
    BkfClient(
        locate: { URL(fileURLWithPath: "/bin/sh") },
        runner: runner,
        timeout: timeout,
        path: { "/fake/bin:/usr/bin" },
        environment: { ["HOME": "/h", "PATH": "/old"] }
    )
}

let bkfTestEnvironment = ["HOME": "/h", "PATH": "/fake/bin:/usr/bin"]
