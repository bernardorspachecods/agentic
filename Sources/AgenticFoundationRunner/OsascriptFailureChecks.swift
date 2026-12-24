import AgenticCore
import Foundation

func osascriptFailureChecks() -> [Outcome] {
    let script = "tell application \"iTerm\"\nend tell"
    let succeeding = OsascriptRunner { ProcessResult(status: 0, stdout: "", stderr: "") }
    let printing = OsascriptRunner { ProcessResult(status: 0, stdout: "7\t0\t31\t1146\t695\n", stderr: "") }
    let refused = OsascriptRunner {
        ProcessResult(status: 1, stdout: "", stderr: "29:46: execution error: iTerm got an error: Can’t get window id 9. (-1728)\n")
    }
    let denied = OsascriptRunner {
        ProcessResult(status: 1, stdout: "", stderr: "execution error: Not authorized to send Apple events to iTerm. (-1743)")
    }
    let unnumbered = OsascriptRunner { ProcessResult(status: 1, stdout: "", stderr: "something went wrong") }
    let timedOut = OsascriptRunner { throw ProcessTimedOut() }
    return [
        expectError("osascript execute: a failure without an error number keeps its text",
                    AppleScriptFailure(number: nil, message: "something went wrong")) {
            try OsascriptListing.execute(script, runner: unnumbered)
        },
        expect("osascript execute: a successful run throws nothing",
               (try? OsascriptListing.execute(script, runner: succeeding, timeout: 30)) != nil, "a clean run threw"),
        expectEqual("osascript execute: a successful run returns what the script printed",
                    try? OsascriptListing.execute(script, runner: printing), "7\t0\t31\t1146\t695\n"),
        expectEqual("osascript execute: the run uses the action timeout",
                    { () -> TimeInterval? in
                        try? OsascriptListing.execute(script, runner: succeeding)
                        return succeeding.timeout
                    }(), OsascriptListing.actionTimeout),
        expectError("osascript execute: a refused script throws its message and error number",
                    AppleScriptFailure(number: -1728, message: "iTerm got an error: Can’t get window id 9.")) {
            try OsascriptListing.execute(script, runner: refused)
        },
        expectError("osascript execute: a denied script names its error number",
                    AppleScriptFailure(number: -1743, message: "Not authorized to send Apple events to iTerm.")) {
            try OsascriptListing.execute(script, runner: denied)
        },
        expectError("osascript execute: a timed out run throws a failure that says so",
                    AppleScriptFailure(number: nil, message: "iTerm did not answer in time.")) {
            try OsascriptListing.execute(script, runner: timedOut)
        },
        expectEqual("osascript failure: stderr without an error number keeps its text",
                    OsascriptListing.failure(stderr: "something went wrong\n"),
                    AppleScriptFailure(number: nil, message: "something went wrong")),
    ]
}
