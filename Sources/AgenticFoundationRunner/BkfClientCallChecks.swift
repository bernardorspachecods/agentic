import Foundation
import AgenticCore

func bkfClientCallChecks() throws -> [Outcome] {
    let launchRecorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: bkfSampleLaunchWithWorktree, stderr: "") }
    let launched = try bkfTestClient(launchRecorder).launch(BkfLaunchRequest(
        agent: .codex, dir: "/Volumes/Sample/repo", title: "Sample title", newWorktree: true,
        promptFile: "/Volumes/Sample/prompt.md", model: "gpt-5", effort: "high",
        size: TerminalSize.clamped(columns: 100, rows: 30)
    ))
    let plainRecorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: bkfSampleLaunch, stderr: "") }
    let plainLaunch = try bkfTestClient(plainRecorder).launch(BkfLaunchRequest(agent: .claude, dir: "/Volumes/Sample/repo"))

    let insideTmux = BkfRecorder { _ in ProcessResult(status: 0, stdout: bkfSampleLaunch, stderr: "") }
    _ = try BkfClient(
        locate: { URL(fileURLWithPath: "/bin/sh") }, runner: insideTmux, timeout: 20,
        path: { "/fake/bin:/usr/bin" },
        environment: { ["HOME": "/h", "TMUX": "/tmp/tmux-501/default,1,0", "TMUX_PANE": "%7", "TERM_PROGRAM": "tmux"] }
    ).launch(BkfLaunchRequest(agent: .claude, dir: "/Volumes/Sample/repo"))
    let nameRecorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: "agentic-sample\n", stderr: "") }
    let name = try bkfTestClient(nameRecorder).sessionName(forRepoAt: "/Volumes/Sample/repo")

    let launchArguments = launchRecorder.calls.first?.arguments ?? []
    return [
        expectEqual("bkf client: a call uses the configured executable", nameRecorder.calls.first?.executable.path, "/bin/sh"),
        expectEqual("bkf client: a call passes the 20 second timeout", nameRecorder.calls.first?.timeout, 20),
        expectEqual("bkf client: the environment is the given one with the login PATH",
                    nameRecorder.calls.first?.environment, bkfTestEnvironment),
        expectEqual("bkf client: a launch never carries TMUX or TMUX_PANE, so bkf places the window by the repo's rule",
                    insideTmux.calls.first?.environment.keys.sorted(), ["HOME", "PATH", "TERM_PROGRAM"]),
        expectEqual("bkf client: launch arguments with every option set", launchArguments, [
            "launch", "codex", "--dir", "/Volumes/Sample/repo", "--title", "Sample title", "--worktree", "new",
            "--prompt-file", "/Volumes/Sample/prompt.md", "--model", "gpt-5", "--effort", "high",
            "--size", "100x30", "--no-attach", "--json",
        ]),
        expectEqual("bkf client: launch decodes the session, window, worktree, branch and attach need",
                    "\(launched.session)|\(launched.window)|\(launched.worktree ?? "-")|\(launched.branch ?? "-")|\(launched.needsAttach)",
                    "agentic-sample|@4|/Volumes/Sample/wt|sample-title|true"),
        expectEqual("bkf client: launch without a title or worktree passes neither", plainRecorder.calls.first?.arguments, [
            "launch", "claude", "--dir", "/Volumes/Sample/repo", "--no-attach", "--json",
        ]),
        expectEqual("bkf client: launch decodes the session and window of a plain launch",
                    "\(plainLaunch.session)|\(plainLaunch.window)", "agentic-sample|@5"),
        expectEqual("bkf client: sessionName runs launch --session-name and trims the name",
                    nameRecorder.calls.first?.arguments, ["launch", "--session-name", "--dir", "/Volumes/Sample/repo"]),
        expectEqual("bkf client: sessionName returns the trimmed name", name, "agentic-sample"),
    ]
}
