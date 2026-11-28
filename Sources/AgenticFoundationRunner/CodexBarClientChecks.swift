import Foundation
import AgenticCore

/// Records every call and answers with `answer`. It never starts a process.
final class CodexBarRecorder: ProcessRunning, @unchecked Sendable {
    struct Call: Equatable {
        let executable: URL
        let arguments: [String]
        let timeout: TimeInterval?
    }

    private let lock = NSLock()
    private var recorded: [Call] = []
    private let answer: @Sendable () throws -> ProcessResult

    init(answer: @escaping @Sendable () throws -> ProcessResult) {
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
        recorded.append(Call(executable: executable, arguments: arguments, timeout: timeout))
        lock.unlock()
        return try answer()
    }
}

/// The client runs exactly the agreed command, through the seam, and parses what it prints.
func codexBarClientChecks() throws -> [Outcome] {
    let shell = URL(fileURLWithPath: "/bin/sh")
    let clock = Date(timeIntervalSince1970: 1_000)
    let recorder = CodexBarRecorder { ProcessResult(status: 0, stdout: sanitizedUsageSample, stderr: "") }
    let snapshot = try CodexBarUsage(executable: shell, runner: recorder, now: { clock }).fetch()
    let calls = recorder.calls
    return [
        expectEqual("codexbar client: exactly one call", calls.count, 1),
        expectEqual("codexbar client: exact arguments",
                    calls.first?.arguments, ["usage", "--provider", "both", "--json"]),
        expectEqual("codexbar client: the given executable is run", calls.first?.executable, shell),
        expectEqual("codexbar client: default timeout is 20 seconds", calls.first?.timeout, 20),
        expectEqual("codexbar client: snapshot uses the injected clock", snapshot.fetchedAt, clock),
        expectEqual("codexbar client: output is parsed", snapshot.providers.map(\.provider), [.claude, .codex]),
    ]
}

/// Typed failures: each one comes from the place the brief names, and nothing is run when a
/// refusal is due before the process starts.
func codexBarErrorChecks() throws -> [Outcome] {
    try withSandbox { base in
        let folder = base.appendingPathComponent("a-folder", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let missingRunner = CodexBarRecorder { ProcessResult(status: 0, stdout: "[]", stderr: "") }
        let shell = URL(fileURLWithPath: "/bin/sh")
        let longStderr = "  " + String(repeating: "x", count: 500) + "  "
        let failing = CodexBarRecorder { ProcessResult(status: 3, stdout: "", stderr: longStderr) }
        let timingOut = CodexBarRecorder { throw ProcessTimedOut() }
        let broken = CodexBarRecorder { throw CheckFailure(message: "could not start") }
        let garbage = CodexBarRecorder { ProcessResult(status: 0, stdout: "{", stderr: "") }
        let partial = CodexBarRecorder { ProcessResult(status: 1, stdout: partialUsageSample, stderr: "codex failed") }
        let onlyErrors = CodexBarRecorder { ProcessResult(status: 1, stdout: codexErrorElement, stderr: "") }
        let custom = CodexBarRecorder { ProcessResult(status: 0, stdout: "[]", stderr: "") }
        _ = try? CodexBarUsage(executable: shell, runner: custom, timeout: 5).fetch()
        return [
            expectError("codexbar errors: missing executable is cliNotFound", CodexBarUsageError.cliNotFound) {
                try CodexBarUsage(executable: base.appendingPathComponent("missing"), runner: missingRunner).fetch()
            },
            expectError("codexbar errors: a folder is cliNotFound", CodexBarUsageError.cliNotFound) {
                try CodexBarUsage(executable: folder, runner: missingRunner).fetch()
            },
            expectEqual("codexbar errors: nothing runs when the executable is missing",
                        missingRunner.calls.count, 0),
            expectError("codexbar errors: non-zero status keeps status and trimmed bounded stderr",
                        CodexBarUsageError.commandFailed(status: 3, stderr: String(repeating: "x", count: 200))) {
                try CodexBarUsage(executable: shell, runner: failing).fetch()
            },
            expectError("codexbar errors: a timed-out run is timedOut", CodexBarUsageError.timedOut) {
                try CodexBarUsage(executable: shell, runner: timingOut).fetch()
            },
            expectError("codexbar errors: a run that cannot start is cliNotFound", CodexBarUsageError.cliNotFound) {
                try CodexBarUsage(executable: shell, runner: broken).fetch()
            },
            expectError("codexbar errors: unparseable stdout is unrecognizedFormat", CodexBarUsageError.unrecognizedFormat) {
                try CodexBarUsage(executable: shell, runner: garbage).fetch()
            },
            expectEqual("codexbar errors: non-zero status keeps the providers that succeeded",
                        try CodexBarUsage(executable: shell, runner: partial).fetch().providers.map(\.provider),
                        [.claude]),
            expectError("codexbar errors: non-zero status with no usable provider is commandFailed",
                        CodexBarUsageError.commandFailed(status: 1, stderr: "")) {
                try CodexBarUsage(executable: shell, runner: onlyErrors).fetch()
            },
            expectEqual("codexbar errors: a custom timeout is passed through",
                        custom.calls.last?.timeout, 5),
        ]
    }
}

/// `CodexBarLocator.find`: the default list, and the first runnable candidate wins.
func codexBarLocatorChecks() throws -> [Outcome] {
    try withSandbox { base in
        let plain = base.appendingPathComponent("not-executable")
        try write(plain, "text")
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: plain.path)
        let missing = base.appendingPathComponent("missing-codexbar").path
        return [
            expectEqual("codexbar locator: default candidates in order",
                        CodexBarLocator.candidates,
                        ["/opt/homebrew/bin/codexbar", "/usr/local/bin/codexbar",
                         "/Applications/CodexBar.app/Contents/Helpers/CodexBarCLI"]),
            expectEqual("codexbar locator: first runnable candidate wins",
                        CodexBarLocator.find(candidates: [missing, plain.path, "/bin/sh", "/usr/bin/env"])?.path,
                        "/bin/sh"),
            expect("codexbar locator: nothing runnable gives nil",
                   CodexBarLocator.find(candidates: [missing, plain.path]) == nil,
                   "a candidate was returned"),
        ]
    }
}
