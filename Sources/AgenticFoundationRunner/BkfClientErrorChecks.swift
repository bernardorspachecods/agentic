import Foundation
import AgenticCore

/// Each refusal and failure of the client, with no real `bkf`: the exit status mapped to its error,
/// the standard error line without its prefix, nothing run when the executable is missing or the
/// id is an option, and output that does not match the contract.
func bkfClientErrorChecks() throws -> [Outcome] {
    try withSandbox { base in
        let folder = base.appendingPathComponent("a-folder", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let missingRecorder = BkfRecorder()
        let missing = BkfClient(locate: { base.appendingPathComponent("missing-bkf") }, runner: missingRecorder,
                                path: { "/fake/bin" }, environment: { [:] })
        let noneRecorder = BkfRecorder()
        let none = BkfClient(locate: { nil }, runner: noneRecorder, path: { "/fake/bin" }, environment: { [:] })
        let folderRecorder = BkfRecorder()
        let folderClient = BkfClient(locate: { folder }, runner: folderRecorder, path: { "/fake/bin" }, environment: { [:] })
        let started = BkfClient(locate: { URL(fileURLWithPath: "/bin/sh") },
                                runner: CheckRunnerThrowing(), path: { "/fake/bin" }, environment: { [:] })
        func answering(_ status: Int32, _ stderr: String = "", stdout: String = "") -> BkfRecorder {
            BkfRecorder { _ in ProcessResult(status: status, stdout: stdout, stderr: stderr) }
        }
        let refusedTask = bkfTestClient(answering(1, "bkf task: unknown task t-9\nmore\n"))
        let refusedLaunch = bkfTestClient(answering(1, "bkf launch: no such repo\n"))
        let plainRefusal = bkfTestClient(answering(1, "   plain refusal  \n"))
        let silentRefusal = bkfTestClient(answering(1, ""))
        let usage = bkfTestClient(answering(2, "bkf task: bad option\n"))
        let unknownStatus = bkfTestClient(answering(3, "boom\n"))
        let timingOut = bkfTestClient(BkfRecorder { _ in throw ProcessTimedOut() }, timeout: 3)
        let garbage = bkfTestClient(answering(0, stdout: "{"))
        let unknownEnum = bkfTestClient(answering(0, stdout: bkfListingJSON(tasks: [bkfTaskJSON(status: "paused")])))
        let foreignSchema = bkfTestClient(answering(0, stdout: bkfListingJSON(schema: 2, tasks: [])))
        let garbageLaunch = bkfTestClient(answering(0, stdout: "not a launch"))
        let emptySession = bkfTestClient(answering(0, stdout: "  \n"))
        let refuseRecorder = BkfRecorder()
        let refuseID = bkfTestClient(refuseRecorder)
        return [
            expectError("bkf client errors: no executable is notInstalled", BkfError.notInstalled) {
                try none.list()
            },
            expectError("bkf client errors: a missing executable is notInstalled", BkfError.notInstalled) {
                try missing.list()
            },
            expectError("bkf client errors: a folder is notInstalled", BkfError.notInstalled) {
                try folderClient.list()
            },
            expectEqual("bkf client errors: nothing runs when the executable is missing",
                        missingRecorder.calls.count + noneRecorder.calls.count + folderRecorder.calls.count, 0),
            expectError("bkf client errors: a run that cannot start is notInstalled", BkfError.notInstalled) {
                try started.list()
            },
            expectError("bkf client errors: a timed-out run is timedOut", BkfError.timedOut) {
                try timingOut.list()
            },
            expectError("bkf client errors: exit 1 strips the task prefix", BkfError.refused("unknown task t-9")) {
                try refusedTask.list()
            },
            expectError("bkf client errors: exit 1 strips the launch prefix", BkfError.refused("no such repo")) {
                try refusedLaunch.list()
            },
            expectError("bkf client errors: exit 1 trims a line without a prefix", BkfError.refused("plain refusal")) {
                try plainRefusal.list()
            },
            expectError("bkf client errors: exit 1 with no message says so", BkfError.refused("bkf printed no message")) {
                try silentRefusal.list()
            },
            expectError("bkf client errors: exit 2 is usage", BkfError.usage("bad option")) {
                try usage.list()
            },
            expectError("bkf client errors: another status is badOutput with the status",
                        BkfError.badOutput("bkf exited with status 3: boom")) {
                try unknownStatus.list()
            },
            expectError("bkf client errors: unreadable listing is badOutput",
                        BkfError.badOutput("bkf printed text that does not match the contract")) {
                try garbage.list()
            },
            expectError("bkf client errors: unknown status is badOutput",
                        BkfError.badOutput("bkf printed text that does not match the contract")) {
                try unknownEnum.list()
            },
            expectError("bkf client errors: a listing with schema 2 is unsupportedSchema(2)",
                        BkfError.unsupportedSchema(2)) {
                try foreignSchema.list()
            },
            expectError("bkf client errors: unreadable launch output is badOutput",
                        BkfError.badOutput("bkf printed text that does not match the contract")) {
                try garbageLaunch.launch(BkfLaunchRequest(agent: .claude, dir: "/d"))
            },
            expectError("bkf client errors: an empty session name is badOutput",
                        BkfError.badOutput("bkf printed no session name")) {
                try emptySession.sessionName(forRepoAt: "/d")
            },
            expectError("bkf client errors: an id that starts with a dash is a usage error, not run",
                        BkfError.usage("task id is empty or starts with a dash")) {
                try refuseID.mergeEnter(id: "--all")
            },
            expectError("bkf client errors: an empty id is a usage error, not run",
                        BkfError.usage("task id is empty or starts with a dash")) {
                try refuseID.delete(id: "")
            },
            expectEqual("bkf client errors: refused ids start no process", refuseRecorder.calls.count, 0),
        ]
    }
}

/// A runner whose start fails with an ordinary error, not a timeout.
struct CheckRunnerThrowing: ProcessRunning {
    func run(_ executable: URL, arguments: [String], environment: [String: String]) throws -> ProcessResult {
        throw CheckFailure(message: "could not start")
    }
}
