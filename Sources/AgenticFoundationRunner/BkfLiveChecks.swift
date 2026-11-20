import Foundation
import AgenticCore

/// The "bkf live" group: the app's `BkfClient` against a real `bkf` executable named by `AGENTIC_BKF_LIVE`.
/// It runs only when that variable is set; otherwise one SKIP line says so. The task store and the tmux
/// socket come from the environment (`BKF_TASKS_DIR`, `BKF_TMUX_SOCKET`), and agents come from `PATH`:
/// agent-skills/tests/e2e-agent-cli.sh sets all of them to its sandbox, so no real store or agent runs.
func bkfLiveChecks() throws -> [Outcome] {
    let environment = ProcessInfo.processInfo.environment
    guard let shim = environment["AGENTIC_BKF_LIVE"], !shim.isEmpty else {
        return [skipped("bkf live", "AGENTIC_BKF_LIVE is not set")]
    }
    let path = environment["PATH"] ?? "/usr/bin:/bin"
    let client = BkfClient(locate: { URL(fileURLWithPath: shim) }, runner: FoundationProcessRunner(),
                           timeout: 60, path: { path }, environment: { environment })
    return try withSandbox { base in
        let repo = base.appendingPathComponent("repo", isDirectory: true)
        try makeLiveRepo(repo)
        let watch = BkfStoreWatch()
        watch.observe(try client.list())

        let created = try client.create(repoPath: repo.path, title: "Live check", body: "live body", kind: .task)
        let changed = watch.changed()
        let changedAgain = watch.changed()
        let listed = try client.list().tasks.first { $0.id == created.id }
        var outcomes = [
            expectEqual("bkf live: create returns a todo task", created.status, .todo),
            expect("bkf live: a write after a listing is seen by the store watch", changed, "changed() was false"),
            expect("bkf live: a change is reported once", !changedAgain, "changed() was true again"),
            expectEqual("bkf live: list decodes the new task", listed?.title, "Live check"),
        ]

        let launched = try client.launch(BkfLaunchRequest(agent: .claude, dir: repo.path, task: created.id))
        let working = try client.list().tasks.first { $0.id == created.id }
        outcomes += [
            expect("bkf live: launch returns the card, a session and a window",
                   launched.task == created.id && !launched.session.isEmpty && !launched.window.isEmpty,
                   "got \(launched)"),
            expectEqual("bkf live: the launched card is working", working?.status, .working),
            expectEqual("bkf live: the card names the launch window", working?.session?.tmuxWindow, launched.window),
        ]

        let sessionName = try client.sessionName(forRepoAt: repo.path)
        let noTask = try client.launch(BkfLaunchRequest(agent: .claude, dir: repo.path))
        outcomes += [
            expectEqual("bkf live: sessionName matches the launch's session", sessionName, launched.session),
            expect("bkf live: launch without a task opens a window with no card",
                   noTask.task == nil && !noTask.window.isEmpty, "got \(noTask)"),
        ]

        try client.markDone(id: created.id)
        let done = try client.list().tasks.first { $0.id == created.id }
        try client.delete(id: created.id)
        let stillListed = try client.list().tasks.contains { $0.id == created.id }
        outcomes += [
            expectEqual("bkf live: markDone moves the card to done", done?.status, .done),
            expect("bkf live: delete removes the card", !stillListed, "the card is still listed"),
        ]
        return outcomes
    }
}

/// A git repository with one empty commit, so `bkf launch` can make a worktree for its task card.
private func makeLiveRepo(_ url: URL) throws {
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    try liveGit(["init", "-q", "-b", "main", url.path])
    try liveGit(["-C", url.path, "-c", "user.email=live@example.invalid", "-c", "user.name=live",
                 "commit", "--allow-empty", "-q", "-m", "init"])
}

private func liveGit(_ arguments: [String]) throws {
    let result = try FoundationProcessRunner().run(
        URL(fileURLWithPath: "/usr/bin/git"), arguments: arguments,
        environment: ProcessInfo.processInfo.environment, timeout: 30)
    guard result.status == 0 else {
        throw CheckFailure(message: "git \(arguments.joined(separator: " ")): \(result.stderr)")
    }
}
