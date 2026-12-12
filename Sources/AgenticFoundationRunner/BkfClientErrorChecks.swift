import Foundation
import AgenticCore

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
        let prefixed = bkfTestClient(answering(1, "bkf launch: no such repo\nmore\n"))
        let plainRefusal = bkfTestClient(answering(1, "   plain refusal  \n"))
        let silentRefusal = bkfTestClient(answering(1, ""))
        let usage = bkfTestClient(answering(2, "bkf launch: bad option\n"))
        let unknownStatus = bkfTestClient(answering(3, "boom\n"))
        let timingOut = bkfTestClient(BkfRecorder { _ in throw ProcessTimedOut() }, timeout: 3)
        let garbageLaunch = bkfTestClient(answering(0, stdout: "not a launch"))
        let emptySession = bkfTestClient(answering(0, stdout: "  \n"))
        func ask(_ client: BkfClient) throws -> String { try client.sessionName(forRepoAt: "/d") }
        return [
            expectError("bkf client errors: no executable is notInstalled", BkfError.notInstalled) {
                try ask(none)
            },
            expectError("bkf client errors: a missing executable is notInstalled", BkfError.notInstalled) {
                try ask(missing)
            },
            expectError("bkf client errors: a folder is notInstalled", BkfError.notInstalled) {
                try ask(folderClient)
            },
            expectEqual("bkf client errors: nothing runs when the executable is missing",
                        missingRecorder.calls.count + noneRecorder.calls.count + folderRecorder.calls.count, 0),
            expectError("bkf client errors: a run that cannot start is notInstalled", BkfError.notInstalled) {
                try ask(started)
            },
            expectError("bkf client errors: a timed-out run is timedOut", BkfError.timedOut) {
                try ask(timingOut)
            },
            expectError("bkf client errors: exit 1 strips the launch prefix and keeps the first line",
                        BkfError.refused("no such repo")) {
                try ask(prefixed)
            },
            expectError("bkf client errors: exit 1 trims a line without a prefix", BkfError.refused("plain refusal")) {
                try ask(plainRefusal)
            },
            expectError("bkf client errors: exit 1 with no message says so", BkfError.refused("bkf printed no message")) {
                try ask(silentRefusal)
            },
            expectError("bkf client errors: exit 2 is usage", BkfError.usage("bad option")) {
                try ask(usage)
            },
            expectError("bkf client errors: another status is badOutput with the status",
                        BkfError.badOutput("bkf exited with status 3: boom")) {
                try ask(unknownStatus)
            },
            expectError("bkf client errors: unreadable launch output is badOutput",
                        BkfError.badOutput("bkf printed text that does not match the contract")) {
                try garbageLaunch.launch(BkfLaunchRequest(agent: .claude, dir: "/d"))
            },
            expectError("bkf client errors: an empty session name is badOutput",
                        BkfError.badOutput("bkf printed no session name")) {
                try ask(emptySession)
            },
        ]
    }
}

struct CheckRunnerThrowing: ProcessRunning {
    func run(_ executable: URL, arguments: [String], environment: [String: String]) throws -> ProcessResult {
        throw CheckFailure(message: "could not start")
    }
}
