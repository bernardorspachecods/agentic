import Foundation
import AgenticCore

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

func codexBarClientChecks() throws -> [Outcome] {
    let shell = URL(fileURLWithPath: "/bin/sh")
    let recorder = CodexBarRecorder { ProcessResult(status: 0, stdout: claudeUsageSample, stderr: "") }
    let result = CodexBarUsage(executable: shell, runner: recorder).read(.claude)
    return [
        expectEqual("codexbar client: one call, for the one provider, with a 60 second timeout", recorder.calls, [
            .init(executable: shell, arguments: ["usage", "--provider", "claude", "--json"], timeout: 60),
        ]),
        expectEqual("codexbar client: output is parsed", try? result.get().session?.usedPercent, 9),
        expectEqual("codexbar client: every provider has its CodexBar name",
                    UsageProvider.allCases.map { CodexBarUsage.arguments(for: $0)[2] }, ["claude", "codex", "antigravity"]),
    ]
}

func codexBarErrorChecks() throws -> [Outcome] {
    try withSandbox { base in
        let folder = base.appendingPathComponent("a-folder", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let shell = URL(fileURLWithPath: "/bin/sh")
        let unused = CodexBarRecorder { ProcessResult(status: 0, stdout: "[]", stderr: "") }
        func failure(
            _ executable: URL = shell, _ provider: UsageProvider = .claude,
            answer: @escaping @Sendable () throws -> ProcessResult
        ) -> CodexBarUsageError? {
            let result = CodexBarUsage(executable: executable, runner: CodexBarRecorder(answer: answer)).read(provider)
            if case .failure(let error) = result { return error }
            return nil
        }
        _ = CodexBarUsage(executable: base.appendingPathComponent("missing"), runner: unused).read(.claude)
        return [
            expectEqual("codexbar errors: nothing runs when the executable is missing", unused.calls.count, 0),
            expectEqual("codexbar errors: a folder is cliNotFound",
                        failure(folder) { ProcessResult(status: 0, stdout: "[]", stderr: "") }, .cliNotFound),
            expectEqual("codexbar errors: a run that cannot start is cliNotFound",
                        failure { throw CheckFailure(message: "could not start") }, .cliNotFound),
            expectEqual("codexbar errors: a timed-out run is timedOut", failure { throw ProcessTimedOut() }, .timedOut),
            expectEqual("codexbar errors: a non-zero status with no output is commandFailed",
                        failure { ProcessResult(status: 3, stdout: "", stderr: "text") }, .commandFailed(status: 3)),
            expectEqual("codexbar errors: unparseable output is unrecognizedFormat",
                        failure { ProcessResult(status: 0, stdout: "{", stderr: "") }, .unrecognizedFormat),
            expectEqual("codexbar errors: a non-zero status with an error entry is providerFailed",
                        failure(shell, .codex) { ProcessResult(status: 1, stdout: codexExpiredSample, stderr: "") }, .providerFailed),
            expectEqual("codexbar errors: a non-zero status with usage is a success",
                        failure { ProcessResult(status: 1, stdout: claudeUsageSample, stderr: "") }, nil),
        ]
    }
}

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
