import Foundation
import AgenticCore

/// A place a fake `bkf` can be put, read by the client's locator at each call.
private final class LocatedBinary: @unchecked Sendable {
    var url: URL?
}

/// The client finds `bkf` at each command: a missing `bkf` is refused, then a `bkf` installed after the
/// client was made is used by the next call, with no new client.
func bkfLateInstallChecks() -> [Outcome] {
    let binary = LocatedBinary()
    let runner = BkfRecorder { _ in ProcessResult(status: 0, stdout: "{}", stderr: "") }
    let client = BkfClient(locate: { binary.url }, runner: runner, path: { "/fake/bin" }, environment: { [:] })
    var outcomes = [Outcome]()
    outcomes.append(expectError("bkf late install: no bkf at the first call is notInstalled", BkfError.notInstalled) {
        try client.markDone(id: "t-1")
    })
    outcomes.append(expect("bkf late install: nothing ran while bkf was missing", runner.calls.isEmpty))
    binary.url = URL(fileURLWithPath: "/bin/sh")
    outcomes.append(expect("bkf late install: the next call runs the bkf installed since the client was made",
                           (try? client.markDone(id: "t-1")) != nil))
    outcomes.append(expectEqual("bkf late install: exactly one process ran, with the located executable",
                                runner.calls.map(\.executable), [URL(fileURLWithPath: "/bin/sh")]))
    return outcomes
}
