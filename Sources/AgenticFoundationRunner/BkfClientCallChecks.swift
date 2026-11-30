import Foundation
import AgenticCore

/// Each client call: the exact arguments, the environment with the login `PATH`, the timeout, the
/// body file written then removed, and the typed outcome decoded from the printed text.
func bkfClientCallChecks() throws -> [Outcome] {
    var outcomes = try bkfClientEditChecks()
    let listRecorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: bkfSampleListing, stderr: "") }
    let listing = try bkfTestClient(listRecorder).list()
    let listCall = listRecorder.calls.first

    let bodySeen = BkfBox<String>()
    let createRecorder = BkfRecorder { arguments in
        if let index = arguments.firstIndex(of: "--body-file"),
           let text = try? String(contentsOfFile: arguments[index + 1], encoding: .utf8) {
            bodySeen.value = text
        }
        return ProcessResult(status: 0, stdout: bkfSampleNewTask, stderr: "")
    }
    let created = try bkfTestClient(createRecorder).create(
        repoPath: "/Volumes/Sample/repo", title: "Sample title", body: "Body text\nline two",
        source: "https://example.com/source", kind: .handoff
    )
    let createCall = createRecorder.calls.first
    let bodyPath = createCall?.arguments.firstIndex(of: "--body-file").map { createCall!.arguments[$0 + 1] }
    let bareRecorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: bkfSampleNewTask, stderr: "") }
    _ = try bkfTestClient(bareRecorder).create(repoPath: "/Volumes/Sample/repo", title: "Bare")
    let bareArguments = bareRecorder.calls.first?.arguments ?? []

    let askRecorder = BkfRecorder()
    try bkfTestClient(askRecorder).askToMerge(id: "t-001")
    let leaveRecorder = BkfRecorder()
    try bkfTestClient(leaveRecorder).mergeLeave(id: "t-001")
    let sendRecorder = BkfRecorder()
    try bkfTestClient(sendRecorder).send(id: "t-001", text: "Merge now: run `bkf merge wait`.")
    let statusRecorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: bkfSampleMergeStatus, stderr: "") }
    let mergeStatus = try bkfTestClient(statusRecorder).mergeStatus()
    let deleteRecorder = BkfRecorder()
    try bkfTestClient(deleteRecorder).delete(id: "t-001")

    let launchRecorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: bkfSampleLaunchWithTask, stderr: "") }
    let launched = try bkfTestClient(launchRecorder).launch(BkfLaunchRequest(
        agent: .codex, dir: "/Volumes/Sample/repo", task: "t-001", promptFile: "/Volumes/Sample/prompt.md",
        model: "gpt-5", effort: "high", size: TerminalSize.clamped(columns: 100, rows: 30)
    ))
    let plainRecorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: bkfSampleLaunchNoTask, stderr: "") }
    let plainLaunch = try bkfTestClient(plainRecorder).launch(BkfLaunchRequest(agent: .claude, dir: "/Volumes/Sample/repo"))

    let insideTmux = BkfRecorder { _ in ProcessResult(status: 0, stdout: bkfSampleLaunchNoTask, stderr: "") }
    _ = try BkfClient(
        locate: { URL(fileURLWithPath: "/bin/sh") }, runner: insideTmux, timeout: 20,
        path: { "/fake/bin:/usr/bin" },
        environment: { ["HOME": "/h", "TMUX": "/tmp/tmux-501/default,1,0", "TMUX_PANE": "%7", "TERM_PROGRAM": "tmux"] }
    ).launch(BkfLaunchRequest(agent: .claude, dir: "/Volumes/Sample/repo"))
    let nameRecorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: "agentic-sample\n", stderr: "") }
    let name = try bkfTestClient(nameRecorder).sessionName(forRepoAt: "/Volumes/Sample/repo")

    let launchArguments = launchRecorder.calls.first?.arguments ?? []
    let bodyFileGone = bodyPath.map { !exists(URL(fileURLWithPath: $0)) } ?? false
    outcomes += [
        expectEqual("bkf client: list runs exactly task list --json",
                    listCall?.arguments, ["task", "list", "--json"]),
        expectEqual("bkf client: list uses the configured executable", listCall?.executable.path, "/bin/sh"),
        expectEqual("bkf client: list passes the 20 second timeout", listCall?.timeout, 20),
        expectEqual("bkf client: the environment is the given one with the login PATH",
                    listCall?.environment, bkfTestEnvironment),
        expectEqual("bkf client: a launch never carries TMUX or TMUX_PANE, so bkf places the window by the repo's rule",
                    insideTmux.calls.first?.environment.keys.sorted(), ["HOME", "PATH", "TERM_PROGRAM"]),
        expectEqual("bkf client: list decodes the listing", listing.generation, 7),
        expectEqual("bkf client: create passes the title, repo, source, kind and no parent",
                    Array(createCall?.arguments.prefix(6) ?? []),
                    ["task", "new", "--repo", "/Volumes/Sample/repo", "--title", "Sample title"]),
        expectEqual("bkf client: create passes the body file option", createCall?.arguments[6], "--body-file"),
        expectEqual("bkf client: create passes source and kind after the body file",
                    Array(createCall?.arguments.dropFirst(8) ?? []),
                    ["--source", "https://example.com/source", "--kind", "handoff", "--no-parent", "--json"]),
        expectEqual("bkf client: the body is in the temporary file while bkf runs", bodySeen.value, "Body text\nline two"),
        expect("bkf client: the body file is removed after the call", bodyPath != nil && bodyFileGone,
               "the body file is still there or was not passed"),
        expectEqual("bkf client: create decodes the new task", created.id, "t-009"),
        expectEqual("bkf client: create without options passes no source or kind",
                    bareArguments.contains("--source") || bareArguments.contains("--kind"), false),
        expectEqual("bkf client: create without options has ten arguments", bareArguments.count, 10),
        expectEqual("bkf client: askToMerge types the merge message with task send, the id last", askRecorder.calls.first?.arguments,
                    ["task", "send", "--text", MergeQueueText.asked, "t-001"]),
        expectEqual("bkf client: mergeLeave runs merge leave --task with the id", leaveRecorder.calls.first?.arguments,
                    ["merge", "leave", "--task", "t-001"]),
        expectEqual("bkf client: send types the text with task send, the id last",
                    sendRecorder.calls.first?.arguments, ["task", "send", "--text", "Merge now: run `bkf merge wait`.", "t-001"]),
        expectEqual("bkf client: mergeStatus runs merge status --json", statusRecorder.calls.first?.arguments,
                    ["merge", "status", "--json"]),
        expectEqual("bkf client: mergeStatus decodes the queue's task position", mergeStatus.standing(ofTask: "t-001"),
                    .waiting(ahead: 1)),
        expectEqual("bkf client: delete runs task delete with the id", deleteRecorder.calls.first?.arguments,
                    ["task", "delete", "t-001"]),
        expectEqual("bkf client: launch arguments with every option set", launchArguments, [
            "launch", "codex", "--dir", "/Volumes/Sample/repo", "--task", "t-001",
            "--prompt-file", "/Volumes/Sample/prompt.md", "--model", "gpt-5", "--effort", "high",
            "--size", "100x30", "--no-attach", "--json",
        ]),
        expectEqual("bkf client: launch decodes the task, session, window, worktree, branch and attach need",
                    "\(launched.task ?? "-")|\(launched.session)|\(launched.window)|\(launched.worktree ?? "-")|\(launched.branch ?? "-")|\(launched.needsAttach)",
                    "t-001|agentic-sample|@4|/Volumes/Sample/wt|task/t-001|true"),
        expectEqual("bkf client: launch without a task passes --no-task", plainRecorder.calls.first?.arguments, [
            "launch", "claude", "--dir", "/Volumes/Sample/repo", "--no-task", "--no-attach", "--json",
        ]),
        expectEqual("bkf client: launch without a task decodes a null task",
                    plainLaunch.task, nil),
        expectEqual("bkf client: sessionName runs launch --session-name and trims the name",
                    nameRecorder.calls.first?.arguments, ["launch", "--session-name", "--dir", "/Volumes/Sample/repo"]),
        expectEqual("bkf client: sessionName returns the trimmed name", name, "agentic-sample"),
    ]
    return outcomes
}
