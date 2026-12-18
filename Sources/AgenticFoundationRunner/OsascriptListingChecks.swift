import Foundation
import AgenticCore

final class OsascriptRunner: ProcessRunning, @unchecked Sendable {
    private(set) var executable: URL?
    private(set) var arguments: [String]?
    private(set) var timeout: TimeInterval?
    private let outcome: () throws -> ProcessResult

    init(outcome: @escaping () throws -> ProcessResult) {
        self.outcome = outcome
    }

    func run(_ executable: URL, arguments: [String], environment: [String: String]) throws -> ProcessResult {
        try run(executable, arguments: arguments, environment: environment, timeout: nil)
    }

    func run(_ executable: URL, arguments: [String], environment: [String: String], timeout: TimeInterval?) throws -> ProcessResult {
        self.executable = executable
        self.arguments = arguments
        self.timeout = timeout
        return try outcome()
    }
}

func osascriptListingChecks() -> [Outcome] {
    let script = "tell application \"iTerm\"\nreturn \"\"\nend tell"
    let listing = "1\t0\t25\t800\t600\t/Users/x/a\n"
    let succeeding = OsascriptRunner { ProcessResult(status: 0, stdout: listing, stderr: "") }
    let output = OsascriptListing.output(of: script, runner: succeeding)
    let failing = OsascriptRunner { ProcessResult(status: 1, stdout: listing, stderr: "boom") }
    let timedOut = OsascriptRunner { throw ProcessTimedOut() }
    let unlaunchable = OsascriptRunner { throw CocoaError(.fileNoSuchFile) }
    let silent = OsascriptRunner { ProcessResult(status: 0, stdout: "", stderr: "") }
    return [
        expectEqual("osascript listing: the listing runs /usr/bin/osascript",
                    succeeding.executable, URL(fileURLWithPath: "/usr/bin/osascript")),
        expectEqual("osascript listing: the script is passed after -e",
                    succeeding.arguments, ["-e", script]),
        expectEqual("osascript listing: the run has a 5 second timeout",
                    succeeding.timeout, 5),
        expectEqual("osascript listing: a successful run returns its output",
                    output, listing),
        expectEqual("osascript listing: a non-zero exit returns no listing",
                    OsascriptListing.output(of: script, runner: failing), ""),
        expectEqual("osascript listing: a timed out run returns no listing",
                    OsascriptListing.output(of: script, runner: timedOut), ""),
        expectEqual("osascript listing: a run that cannot start returns no listing",
                    OsascriptListing.output(of: script, runner: unlaunchable), ""),
        expectEqual("osascript listing: an empty successful run returns no listing",
                    OsascriptListing.output(of: script, runner: silent), ""),
    ]
}
