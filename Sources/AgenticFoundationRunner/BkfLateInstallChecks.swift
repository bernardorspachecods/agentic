import Foundation
import AgenticCore

private final class LocatedBinary: @unchecked Sendable {
    var url: URL?
}

func bkfLateInstallChecks() -> [Outcome] {
    let binary = LocatedBinary()
    let runner = BkfRecorder { _ in ProcessResult(status: 0, stdout: "agentic-sample\n", stderr: "") }
    let client = BkfClient(locate: { binary.url }, runner: runner, path: { "/fake/bin" }, environment: { [:] })
    var outcomes = [Outcome]()
    outcomes.append(expectError("bkf late install: no bkf at the first call is notInstalled", BkfError.notInstalled) {
        try client.sessionName(forRepoAt: "/d")
    })
    outcomes.append(expect("bkf late install: nothing ran while bkf was missing", runner.calls.isEmpty))
    binary.url = URL(fileURLWithPath: "/bin/sh")
    outcomes.append(expect("bkf late install: the next call runs the bkf installed since the client was made",
                           (try? client.sessionName(forRepoAt: "/d")) != nil))
    outcomes.append(expectEqual("bkf late install: exactly one process ran, with the located executable",
                                runner.calls.map(\.executable), [URL(fileURLWithPath: "/bin/sh")]))
    return outcomes
}
