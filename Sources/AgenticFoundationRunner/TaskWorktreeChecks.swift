import Foundation
import AgenticCore

/// A task card with fixed dates, for the worktree and prompt checks.
func worktreeTask(title: String = "Fix login", id: String = "t20261119-103000-3f2a") -> TaskCard {
    TaskCard(id: id, repoID: "repo", title: title, status: .todo,
             created: Date(timeIntervalSince1970: 0), updated: Date(timeIntervalSince1970: 0))
}

private func gitOK(_ text: String) -> ProcessResult {
    ProcessResult(status: 0, stdout: text, stderr: "")
}

private func gitFail(_ status: Int32, _ stderr: String) -> ProcessResult {
    ProcessResult(status: status, stdout: "", stderr: stderr)
}

/// A git stand-in: each verb answers from the given values, and nothing is run.
/// The `git -C <root>` prefix is part of every argument list the unit builds.
func gitStandIn(
    root: String, inRepo: Bool = true, branchAtPath: String? = nil,
    addStatus: Int32 = 0, addStderr: String = "", ignored: Int32 = 1
) -> RecordingRunner {
    return RecordingRunner { arguments in
        let verb = arguments.dropFirst(2).joined(separator: " ")
        if verb == "rev-parse --show-toplevel" {
            return inRepo ? gitOK(root + "\n") : gitFail(128, "fatal: not a git repository")
        }
        if verb == "rev-parse --abbrev-ref HEAD" {
            return branchAtPath.map { gitOK($0 + "\n") } ?? gitFail(128, "fatal: bad revision")
        }
        if verb.hasPrefix("worktree add") {
            return gitFail(addStatus, addStderr)
        }
        if verb.hasPrefix("check-ignore") {
            return gitFail(ignored, "")
        }
        if verb == "rev-parse --git-common-dir" {
            return gitOK(".git\n")
        }
        return gitFail(1, "unexpected: \(verb)")
    }
}

/// `TaskWorktree.prepare` with a stand-in git: the exact calls and their order, the exclude file,
/// the reuse rule, the typed errors, and the slug rule through the path it builds.
func taskWorktreeChecks() throws -> [Outcome] {
    try withSandbox { base in
        let repo = base.appendingPathComponent("repo", isDirectory: true)
        let root = repo.path
        let task = worktreeTask()
        let worktreePath = root + "/.claude/worktrees/task-fix-login-3f2a"
        let addCall = ["-C", root, "worktree", "add", "-b", "task/fix-login-3f2a", worktreePath, "HEAD"]
        var outcomes = [Outcome]()

        // Not ignored yet: worktree add, then the exclude line is created in a folder that has no file.
        try FileManager.default.createDirectory(at: repo.appendingPathComponent(".git"), withIntermediateDirectories: true)
        let fresh = gitStandIn(root: root)
        let prepared = try TaskWorktree(git: fakeTmuxURL, runner: fresh).prepare(repoPath: root, task: task)
        outcomes.append(expectEqual("task worktree: new worktree path and branch",
                                    prepared, TaskWorktree.Prepared(path: worktreePath, branch: "task/fix-login-3f2a")))
        outcomes.append(expectEqual("task worktree: exact calls and order (not ignored)", fresh.calls.map(\.arguments), [
            ["-C", root, "rev-parse", "--show-toplevel"],
            addCall,
            ["-C", root, "check-ignore", "-q", ".claude/worktrees/x"],
            ["-C", root, "rev-parse", "--git-common-dir"],
        ]))
        outcomes.append(expectEqual("task worktree: exclude file created with the line",
                                    contents(repo.appendingPathComponent(".git/info/exclude")), "/.claude/worktrees/\n"))
        outcomes.append(expect("task worktree: git is run with the program's own URL",
                               fresh.calls.allSatisfy { $0.executable == fakeTmuxURL }))

        // Exclude file already ends without a newline: one is added before the line.
        try write(repo.appendingPathComponent(".git/info/exclude"), "node_modules")
        _ = try TaskWorktree(git: fakeTmuxURL, runner: gitStandIn(root: root)).prepare(repoPath: root, task: task)
        outcomes.append(expectEqual("task worktree: newline added before the line when missing",
                                    contents(repo.appendingPathComponent(".git/info/exclude")),
                                    "node_modules\n/.claude/worktrees/\n"))

        // Exclude file ends with a newline: the line is appended with no blank line.
        try write(repo.appendingPathComponent(".git/info/exclude"), "keep\n")
        _ = try TaskWorktree(git: fakeTmuxURL, runner: gitStandIn(root: root)).prepare(repoPath: root, task: task)
        outcomes.append(expectEqual("task worktree: line appended after a trailing newline",
                                    contents(repo.appendingPathComponent(".git/info/exclude")),
                                    "keep\n/.claude/worktrees/\n"))

        // Already ignored: no worktree change to the exclude file, and no common-dir call.
        try FileManager.default.removeItem(at: repo.appendingPathComponent(".git/info/exclude"))
        let ignoring = gitStandIn(root: root, ignored: 0)
        _ = try TaskWorktree(git: fakeTmuxURL, runner: ignoring).prepare(repoPath: root, task: task)
        outcomes.append(expectEqual("task worktree: ignored folder means exact calls without the common dir", ignoring.calls.map(\.arguments), [
            ["-C", root, "rev-parse", "--show-toplevel"],
            addCall,
            ["-C", root, "check-ignore", "-q", ".claude/worktrees/x"],
        ]))
        outcomes.append(expect("task worktree: ignored folder writes no exclude file",
                               !exists(repo.appendingPathComponent(".git/info/exclude"))))

        // check-ignore failing with a status other than 0 or 1 is a typed error.
        let broken = gitStandIn(root: root, ignored: 128)
        outcomes.append(expectError("task worktree: check-ignore failure is a typed error",
                                    TaskWorktreeError.commandFailed(step: "check-ignore", status: 128, stderr: "")) {
            try TaskWorktree(git: fakeTmuxURL, runner: broken).prepare(repoPath: root, task: task)
        })

        // A folder that is not a git repository: nil, and no further call.
        let plain = gitStandIn(root: root, inRepo: false)
        outcomes.append(expectEqual("task worktree: a non-git folder gives nil",
                                    try TaskWorktree(git: fakeTmuxURL, runner: plain).prepare(repoPath: root, task: task), nil))
        outcomes.append(expectEqual("task worktree: a non-git folder makes one call only", plain.calls.count, 1))

        // An existing folder on the task's branch is reused: no worktree add.
        let onBranch = base.appendingPathComponent("repo/.claude/worktrees/task-fix-login-3f2a", isDirectory: true)
        try FileManager.default.createDirectory(at: onBranch, withIntermediateDirectories: true)
        let reuse = gitStandIn(root: root, branchAtPath: "task/fix-login-3f2a", ignored: 0)
        outcomes.append(expectEqual("task worktree: existing folder on the task branch is reused",
                                    try TaskWorktree(git: fakeTmuxURL, runner: reuse).prepare(repoPath: root, task: task),
                                    TaskWorktree.Prepared(path: worktreePath, branch: "task/fix-login-3f2a")))
        outcomes.append(expectEqual("task worktree: reuse runs no worktree add", reuse.calls.map(\.arguments), [
            ["-C", root, "rev-parse", "--show-toplevel"],
            ["-C", worktreePath, "rev-parse", "--abbrev-ref", "HEAD"],
            ["-C", root, "check-ignore", "-q", ".claude/worktrees/x"],
        ]))

        // An existing folder on another branch is refused, and nothing is added.
        let otherBranch = gitStandIn(root: root, branchAtPath: "main")
        outcomes.append(expectError("task worktree: existing folder on another branch is refused",
                                    TaskWorktreeError.pathOccupied(worktreePath)) {
            try TaskWorktree(git: fakeTmuxURL, runner: otherBranch).prepare(repoPath: root, task: task)
        })
        outcomes.append(expect("task worktree: refusal runs no worktree add",
                               !otherBranch.calls.contains { $0.arguments.contains("add") }))

        // A failing worktree add is a typed error carrying git's stderr, and nothing follows it.
        let failing = gitStandIn(root: root, addStatus: 128, addStderr: "fatal: a branch named 'task/fix-signup-3f2a' already exists")
        outcomes.append(expectError("task worktree: a failing worktree add carries git's stderr",
                                    TaskWorktreeError.commandFailed(step: "worktree add", status: 128,
                                                                    stderr: "fatal: a branch named 'task/fix-signup-3f2a' already exists")) {
            try TaskWorktree(git: fakeTmuxURL, runner: failing).prepare(repoPath: root, task: worktreeTask(title: "Fix signup"))
        })
        outcomes.append(expectEqual("task worktree: nothing runs after a failing worktree add", failing.calls.count, 2))

        // An id that is not valid is refused before any git call.
        let hostile = gitStandIn(root: root)
        outcomes.append(expectError("task worktree: an invalid id is refused before git runs",
                                    TaskWorktreeError.invalidTaskID("../x")) {
            try TaskWorktree(git: fakeTmuxURL, runner: hostile).prepare(repoPath: root, task: worktreeTask(id: "../x"))
        })
        outcomes.append(expectEqual("task worktree: an invalid id makes no call", hostile.calls.count, 0))

        outcomes += slugOutcomes(root: root)
        return outcomes
    }
}

/// The slug rule, seen through the branch name: accents folded, empty and symbol-only titles
/// become `task`, the title part is at most 30 characters, and the last 4 characters of the id follow.
private func slugOutcomes(root: String) -> [Outcome] {
    let id = "t20261119-103000-ab12"
    let cases: [(label: String, title: String, branch: String)] = [
        ("accented title", "Ação Final: revisão!", "task/acao-final-revisao-ab12"),
        ("empty title", "   ", "task/task-ab12"),
        ("symbols only", "!!!", "task/task-ab12"),
        ("long title cut at 30", String(repeating: "a", count: 50), "task/" + String(repeating: "a", count: 30) + "-ab12"),
        ("words cut at 30", "one two three four five six seven", "task/one-two-three-four-five-six-se-ab12"),
    ]
    return cases.map { row in
        let runner = gitStandIn(root: root, ignored: 0)
        let prepared = try? TaskWorktree(git: fakeTmuxURL, runner: runner)
            .prepare(repoPath: root, task: worktreeTask(title: row.title, id: id))
        return expectEqual("task worktree slug: \(row.label)", prepared?.branch ?? "none", row.branch)
    }
}
