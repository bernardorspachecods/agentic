import Foundation
import AgenticCore

/// `TaskWorktree.prepare` against a real git in a sandbox folder under the system temp directory.
/// The sandbox repository gets its own identity; no global or user setting is changed.
func taskWorktreeGitChecks() throws -> [Outcome] {
    let gitPath = "/usr/bin/git"
    guard FileManager.default.isExecutableFile(atPath: gitPath) else {
        return [skipped("task worktree real git", "\(gitPath) is missing")]
    }
    return try withSandbox { base in
        let runner = FoundationProcessRunner()
        let git = URL(fileURLWithPath: gitPath)
        let environment = ProcessInfo.processInfo.environment
        let plain = base.appendingPathComponent("plain", isDirectory: true)
        let repo = base.appendingPathComponent("Repo Real", isDirectory: true)
        try FileManager.default.createDirectory(at: plain, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: repo, withIntermediateDirectories: true)
        var outcomes = [Outcome]()

        func run(_ arguments: [String], in folder: URL) throws -> ProcessResult {
            try runner.run(git, arguments: ["-C", folder.path] + arguments, environment: environment)
        }
        _ = try run(["init", "-q"], in: repo)
        _ = try run(["config", "user.name", "Agentic Check"], in: repo)
        _ = try run(["config", "user.email", "check@example.invalid"], in: repo)
        _ = try run(["config", "commit.gpgsign", "false"], in: repo)
        try write(repo.appendingPathComponent("README.md"), "one file\n")
        _ = try run(["add", "README.md"], in: repo)
        _ = try run(["commit", "-q", "-m", "Initial"], in: repo)

        let task = worktreeTask()
        let worktree = TaskWorktree(runner: runner)
        let prepared = try worktree.prepare(repoPath: repo.path, task: task)
        outcomes.append(expectEqual("task worktree real git: branch is created",
                                    prepared?.branch, "task/fix-login-3f2a"))
        let path = prepared?.path ?? ""
        outcomes.append(expect("task worktree real git: the worktree folder exists", exists(URL(fileURLWithPath: path))))
        outcomes.append(expectEqual("task worktree real git: the worktree is on its branch",
                                    try run(["rev-parse", "--abbrev-ref", "HEAD"], in: URL(fileURLWithPath: path)).stdout
                                        .trimmingCharacters(in: .whitespacesAndNewlines),
                                    "task/fix-login-3f2a"))
        outcomes.append(expectEqual("task worktree real git: the main checkout status stays empty",
                                    try run(["status", "--porcelain"], in: repo).stdout, ""))

        let again = try worktree.prepare(repoPath: repo.path, task: task)
        outcomes.append(expectEqual("task worktree real git: a second prepare reuses the worktree",
                                    again, prepared))
        outcomes.append(expectEqual("task worktree real git: status still empty after reuse",
                                    try run(["status", "--porcelain"], in: repo).stdout, ""))

        outcomes.append(expectEqual("task worktree real git: a plain folder gives nil",
                                    try worktree.prepare(repoPath: plain.path, task: task), nil))
        return outcomes
    }
}
