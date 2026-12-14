import Foundation
import AgenticCore

func processTimeoutChecks() throws -> [Outcome] {
    try withSandbox { base in
        let runner = FoundationProcessRunner()
        let environment = ["PATH": "/usr/bin:/bin"]
        let shell = URL(fileURLWithPath: "/bin/sh")
        let pidFile = base.appendingPathComponent("pid").path
        let started = Date()
        var timedOut = false
        do {
            _ = try runner.run(
                shell,
                arguments: ["-c", "echo $$ > \"$0\"; exec /bin/sleep 30", pidFile],
                environment: environment,
                timeout: 0.5
            )
        } catch is ProcessTimedOut {
            timedOut = true
        }
        let elapsed = Date().timeIntervalSince(started)
        let pid = contents(URL(fileURLWithPath: pidFile))
            .flatMap { Int32($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
        let stillRunning = pid.map { kill($0, 0) == 0 } ?? true
        let stubbornPidFile = base.appendingPathComponent("stubborn-pid").path
        let stubbornStarted = Date()
        var stubbornTimedOut = false
        do {
            _ = try runner.run(
                shell,
                arguments: ["-c", "trap '' TERM; echo $$ > \"$0\"; exec /bin/sleep 30", stubbornPidFile],
                environment: environment,
                timeout: 0.5
            )
        } catch is ProcessTimedOut {
            stubbornTimedOut = true
        }
        let stubbornElapsed = Date().timeIntervalSince(stubbornStarted)
        let stubbornPid = contents(URL(fileURLWithPath: stubbornPidFile))
            .flatMap { Int32($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
        let stubbornStillRunning = stubbornPid.map { kill($0, 0) == 0 } ?? true
        let echoed = try runner.run(URL(fileURLWithPath: "/bin/echo"), arguments: ["hello"],
                                    environment: environment, timeout: 10)
        let untimed = try runner.run(URL(fileURLWithPath: "/bin/echo"), arguments: ["plain"], environment: environment)
        let failing = try runner.run(shell, arguments: ["-c", "echo err 1>&2; exit 3"],
                                     environment: environment, timeout: 10)
        let orphanStarted = Date()
        var orphanTimedOut = false
        do {
            _ = try runner.run(shell, arguments: ["-c", "/bin/sleep 8 & echo done"], environment: environment, timeout: 0.5)
        } catch is ProcessTimedOut {
            orphanTimedOut = true
        }
        let orphanElapsed = Date().timeIntervalSince(orphanStarted)
        return [
            expect("process timeout: a child that leaves a process holding its output does not block the call",
                   orphanTimedOut && orphanElapsed < 5, "took \(orphanElapsed) seconds"),
            expect("process timeout: the slow child throws ProcessTimedOut", timedOut, "no timeout was thrown"),
            expect("process timeout: the call returns long before the child would finish",
                   elapsed < 10, "took \(elapsed) seconds"),
            expect("process timeout: the child process is gone",
                   pid != nil && !stillRunning, "pid \(pid.map(String.init) ?? "unknown") still running"),
            expect("process timeout: a child that ignores SIGTERM still times out",
                   stubbornTimedOut, "no timeout was thrown"),
            expect("process timeout: a child that ignores SIGTERM is killed and the call returns",
                   stubbornElapsed < 10, "took \(stubbornElapsed) seconds"),
            expect("process timeout: the SIGTERM-ignoring child process is gone",
                   stubbornPid != nil && !stubbornStillRunning,
                   "pid \(stubbornPid.map(String.init) ?? "unknown") still running"),
            expectEqual("process timeout: a fast command is unaffected", echoed.stdout, "hello\n"),
            expectEqual("process timeout: a fast command has status 0", echoed.status, 0),
            expectEqual("process timeout: a run without timeout still works", untimed.stdout, "plain\n"),
            expectEqual("process timeout: a non-zero status and stderr are returned", failing.status, 3),
            expectEqual("process timeout: stderr is captured", failing.stderr, "err\n"),
        ]
    }
}
