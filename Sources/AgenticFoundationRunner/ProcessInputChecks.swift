import Foundation
import AgenticCore

/// The real process with standard input, on `/bin/sh` only: the input arrives whole, and a cancelled task
/// leaves no child behind.
func processInputChecks() async throws -> [Outcome] {
    let base = FileManager.default.temporaryDirectory
        .appendingPathComponent("agentic-core-checks-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: base) }

    // Larger than a pipe's buffer, so it needs the write and the read to run at the same time.
    let large = Data(repeating: UInt8(ascii: "a"), count: 300_000)
    let echoed = try await runShell("cat", input: large)
    let unread = try await runShell("exit 2", input: large)
    let timedOut = await thrownError { try await runShell("exec /bin/sleep 30", timeout: 0.5) }
    var outcomes = [
        expectEqual("process input: the child reads the whole input", echoed.stdout.utf8.count, large.count),
        expectEqual("process input: a child that never reads it keeps its status", unread.status, 2),
        expect("process input: a slow child times out", timedOut is ProcessTimedOut),
    ]

    // The executable does not exist, so anything but a cancellation means that a start was tried.
    let early = Task {
        try? await Task.sleep(for: .seconds(5))
        _ = try await FoundationProcessRunner().run(
            base.appendingPathComponent("missing"), arguments: [], environment: [:], input: Data(), timeout: 5
        )
    }
    early.cancel()
    let earlyError = await thrownError { try await early.value }
    outcomes.append(expect("process input: a task cancelled before the start starts nothing",
                           earlyError is CancellationError, "threw \(String(describing: earlyError))"))

    // SIGKILL comes 2 seconds after SIGINT, so a child that obeys must be gone before that.
    for (name, trap, limit) in [("a child", "", 1.5), ("a child that ignores SIGINT", "trap '' INT; ", 10)] {
        let pidFile = base.appendingPathComponent(UUID().uuidString)
        let running = Task {
            try await runShell("\(trap)echo $$ > '\(pidFile.path)'; exec /bin/sleep 30")
        }
        let pid = await writtenPid(pidFile)
        let wasRunning = pid.map { kill($0, 0) == 0 } ?? false
        let started = Date()
        running.cancel()
        let error = await thrownError { try await running.value }
        let elapsed = Date().timeIntervalSince(started)
        let stillRunning = pid.map { kill($0, 0) == 0 } ?? true
        outcomes.append(expect("process input: \(name) was running before the cancel", wasRunning))
        outcomes.append(expect("process input: cancelling with \(name) throws a cancellation",
                               error is CancellationError, "threw \(String(describing: error))"))
        outcomes.append(expect("process input: \(name) is gone after a cancel", !stillRunning))
        outcomes.append(expect("process input: cancelling with \(name) returns soon", elapsed < limit, "took \(elapsed) seconds"))
    }
    return outcomes
}

private func runShell(_ script: String, input: Data = Data(), timeout: TimeInterval = 20) async throws -> ProcessResult {
    try await FoundationProcessRunner().run(
        URL(fileURLWithPath: "/bin/sh"), arguments: ["-c", script],
        environment: ["PATH": "/usr/bin:/bin"], input: input, timeout: timeout
    )
}

/// The pid the child wrote, waited for up to 5 seconds.
private func writtenPid(_ file: URL) async -> Int32? {
    for _ in 0..<100 {
        if let pid = contents(file).flatMap({ Int32($0.trimmingCharacters(in: .whitespacesAndNewlines)) }) { return pid }
        try? await Task.sleep(for: .milliseconds(50))
    }
    return nil
}
