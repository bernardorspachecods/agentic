import Foundation
import AgenticCore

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
        let launched = try client.launch(BkfLaunchRequest(agent: .claude, dir: repo.path, title: "Live check",
                                                          newWorktree: true))
        let sessionName = try client.sessionName(forRepoAt: repo.path)
        return [
            expect("bkf live: launch returns a session and a window",
                   !launched.session.isEmpty && !launched.window.isEmpty, "got \(launched)"),
            expectEqual("bkf live: sessionName matches the launch's session", sessionName, launched.session),
        ]
    }
}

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
