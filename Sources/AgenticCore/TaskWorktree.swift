import Foundation

/// The typed errors of `TaskWorktree`. Each is thrown before the step that would have changed more.
public enum TaskWorktreeError: Error, Equatable, Sendable {
    /// The task id is not a valid id, so no path is built from it.
    case invalidTaskID(String)
    /// The worktree path exists and is not a worktree on the task's branch. Nothing was added.
    case pathOccupied(String)
    /// A git call exited with a status it must not exit with. `stderr` is git's own message.
    case commandFailed(step: String, status: Int32, stderr: String)
    /// A git call succeeded but printed something the unit cannot use.
    case unexpectedOutput(step: String, stdout: String)
    /// The exclude file could not be read or written.
    case excludeFailed(String)
}

/// Gives a task its own git worktree on its own branch, so several tasks can run at once in one
/// repository without conflicts. Every git call is an argument array sent through `runner`, never a
/// shell. The unit never removes or prunes a worktree or a branch.
public struct TaskWorktree: Sendable {
    /// Where the task works: the worktree folder and the branch checked out in it.
    public struct Prepared: Equatable, Sendable {
        public let path: String
        public let branch: String

        public init(path: String, branch: String) {
            self.path = path
            self.branch = branch
        }
    }

    /// The line added to `info/exclude` so the main checkout's `git status` does not list worktrees.
    public static let excludeLine = "/.claude/worktrees/"

    public let git: URL
    let runner: any ProcessRunning

    public init(git: URL = URL(fileURLWithPath: "/usr/bin/git"), runner: any ProcessRunning = FoundationProcessRunner()) {
        self.git = git
        self.runner = runner
    }

    /// The worktree for `task` in `repoPath`, created when it is missing. Nil when `repoPath` is not a
    /// git repository, so the task runs in the folder itself. Steps: the repository root, the slug, the
    /// path (reused when it is already on the task's branch), `worktree add`, then the exclude line.
    public func prepare(repoPath: String, task: TaskCard) throws -> Prepared? {
        guard TaskID.isValid(task.id) else { throw TaskWorktreeError.invalidTaskID(task.id) }
        guard let root = try repositoryRoot(repoPath) else { return nil }
        let slug = Repo.slug(task.title, maxLength: 30, fallback: "task") + "-" + String(task.id.suffix(4))
        let branch = "task/" + slug
        let path = root + "/.claude/worktrees/task-" + slug
        if FileManager.default.fileExists(atPath: path) {
            try requireBranch(branch, atPath: path)
        } else {
            _ = try runGit(root, ["worktree", "add", "-b", branch, path, "HEAD"], step: "worktree add")
        }
        try keepOutOfStatus(root: root)
        return Prepared(path: path, branch: branch)
    }

    // MARK: - Private

    /// The top of the repository, or nil when `repoPath` is not inside a git repository.
    private func repositoryRoot(_ repoPath: String) throws -> String? {
        let result = try runner.run(git, arguments: ["-C", repoPath, "rev-parse", "--show-toplevel"], environment: Self.gitEnvironment())
        guard result.status == 0 else { return nil }
        let root = result.stdout.trimmingCharacters(in: .newlines)
        guard !root.isEmpty else {
            throw TaskWorktreeError.unexpectedOutput(step: "rev-parse --show-toplevel", stdout: result.stdout)
        }
        return root
    }

    /// An existing folder at the worktree path is reused only when it is on the task's branch.
    private func requireBranch(_ branch: String, atPath path: String) throws {
        let result = try runner.run(git, arguments: ["-C", path, "rev-parse", "--abbrev-ref", "HEAD"], environment: Self.gitEnvironment())
        guard result.status == 0, result.stdout.trimmingCharacters(in: .whitespacesAndNewlines) == branch else {
            throw TaskWorktreeError.pathOccupied(path)
        }
    }

    /// Adds the exclude line unless `check-ignore` already reports the worktree folder as ignored.
    private func keepOutOfStatus(root: String) throws {
        let result = try runner.run(git, arguments: ["-C", root, "check-ignore", "-q", ".claude/worktrees/x"], environment: Self.gitEnvironment())
        switch result.status {
        case 0:
            return
        case 1:
            let commonDir = try runGit(root, ["rev-parse", "--git-common-dir"], step: "rev-parse --git-common-dir")
                .stdout.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !commonDir.isEmpty else {
                throw TaskWorktreeError.unexpectedOutput(step: "rev-parse --git-common-dir", stdout: commonDir)
            }
            try appendExcludeLine(commonDir: commonDir.hasPrefix("/") ? commonDir : root + "/" + commonDir)
        default:
            throw TaskWorktreeError.commandFailed(step: "check-ignore", status: result.status, stderr: result.stderr)
        }
    }

    /// Appends `excludeLine` to `<common dir>/info/exclude`, creating the folder and the file when
    /// missing. A newline is added first only when the existing text does not end with one.
    private func appendExcludeLine(commonDir: String) throws {
        let file = URL(fileURLWithPath: commonDir, isDirectory: true)
            .appendingPathComponent("info", isDirectory: true)
            .appendingPathComponent("exclude")
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            var text = FileManager.default.fileExists(atPath: file.path)
                ? try String(contentsOf: file, encoding: .utf8)
                : ""
            if !text.isEmpty && !text.hasSuffix("\n") {
                text += "\n"
            }
            text += Self.excludeLine + "\n"
            try Data(text.utf8).write(to: file, options: .atomic)
        } catch {
            throw TaskWorktreeError.excludeFailed(file.path)
        }
    }

    /// Runs one git call in `root` and returns its result when it exits with 0.
    private func runGit(_ root: String, _ arguments: [String], step: String) throws -> ProcessResult {
        let result = try runner.run(git, arguments: ["-C", root] + arguments, environment: Self.gitEnvironment())
        guard result.status == 0 else {
            throw TaskWorktreeError.commandFailed(step: step, status: result.status, stderr: result.stderr)
        }
        return result
    }

    /// The process environment without the variables that would make git work on another repository.
    static func gitEnvironment() -> [String: String] {
        var environment = ProcessInfo.processInfo.environment
        for name in ["GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE", "GIT_COMMON_DIR"] {
            environment.removeValue(forKey: name)
        }
        return environment
    }
}
