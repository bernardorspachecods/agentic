import Foundation
import AgenticCore

/// A runner that starts nothing: it records each call with its tool (`git` or `tmux`), and answers
/// with `answer`, which may also create the folder a `worktree add` names.
private final class RoutingRunner: ProcessRunning, @unchecked Sendable {
    struct Call: Equatable {
        let tool: String
        let arguments: [String]
    }

    private let lock = NSLock()
    private var recorded: [Call] = []
    private let answer: @Sendable (String, [String]) -> ProcessResult

    init(answer: @escaping @Sendable (String, [String]) -> ProcessResult) {
        self.answer = answer
    }

    var calls: [Call] {
        lock.lock()
        defer { lock.unlock() }
        return recorded
    }

    func run(_ executable: URL, arguments: [String], environment: [String: String]) throws -> ProcessResult {
        let tool = executable.lastPathComponent == "git" ? "git" : "tmux"
        lock.lock()
        recorded.append(Call(tool: tool, arguments: arguments))
        lock.unlock()
        return answer(tool, arguments)
    }
}

private let gitURL = URL(fileURLWithPath: "/usr/bin/git")

/// The fake answers: a repository (or a plain folder), a session that exists or not, and a window
/// call that succeeds or fails. `worktree add` creates its folder, as git would.
private func fakeAnswers(root: String, isGit: Bool, sessionExists: Bool, windowFails: Bool) -> RoutingRunner {
    RoutingRunner { tool, arguments in
        func ok(_ text: String = "") -> ProcessResult { ProcessResult(status: 0, stdout: text, stderr: "") }
        if tool == "git" {
            if arguments.contains("rev-parse") {
                return isGit ? ok(root + "\n") : ProcessResult(status: 128, stdout: "", stderr: "not a git repository")
            }
            if arguments.contains("worktree") {
                try? FileManager.default.createDirectory(atPath: arguments[6], withIntermediateDirectories: true)
            }
            return ok()
        }
        switch arguments.first ?? "" {
        case "has-session": return ProcessResult(status: sessionExists ? 0 : 1, stdout: "", stderr: "")
        case "new-session": return ok("@3\n")
        case "new-window":
            return windowFails ? ProcessResult(status: 1, stdout: "", stderr: "no room") : ok("@4\n")
        case "list-clients": return ok()
        case "list-panes": return ok("%36\n%40\n")
        default: return ok()
        }
    }
}

/// `TaskLauncher` against a fake git and a fake tmux in a sandbox store: the exact calls and their
/// order, the prompt file, the card after a start, every refusal and failure, and the pane query.
func taskLauncherChecks() throws -> [Outcome] {
    try withSandbox { base in
        let repoFolder = base.appendingPathComponent("Repo Dir", isDirectory: true)
        try FileManager.default.createDirectory(at: repoFolder, withIntermediateDirectories: true)
        let repoPath = repoFolder.path
        let repo = Repo(id: "repo", name: "Repo Dir", path: repoPath)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let options = try TaskLaunchOptions(implementer: .claude, model: "opus", effort: "high", reviewer: "Ana")
        let cli = "/Users/someone/bin/agentic"
        var outcomes = [Outcome]()

        // A start in a git repository, with no session yet: the new session, then the card.
        let storeDirectory = base.appendingPathComponent("tasks", isDirectory: true)
        let store = TaskStore(directory: storeDirectory)
        let task = try store.create(repoID: repo.id, title: "Fix login", now: now)
        let suffix = String(task.id.suffix(4))
        let branch = "task/fix-login-" + suffix
        let worktree = repoPath + "/.claude/worktrees/task-fix-login-" + suffix
        let promptURL = storeDirectory.appendingPathComponent(task.id + ".prompt.md")
        let commandLine = TaskCommandLine.build(options: options, promptFile: promptURL.path)
        let environment = ["-e", "AGENTIC_TASK=\(task.id)", "-e", "AGENTIC_TASKS_DIR=\(storeDirectory.path)"]

        let created = fakeAnswers(root: repoPath, isGit: true, sessionExists: false, windowFails: false)
        let launcher = TaskLauncher(store: store, tmux: fakeTmuxURL, git: gitURL, runner: created)
        let started = try launcher.start(taskID: task.id, repo: repo, options: options, cliPath: cli, now: now)
        let session = repo.sessionName

        outcomes.append(expectEqual("task launcher start: exact git and tmux calls, in order", created.calls, [
            .init(tool: "git", arguments: ["-C", repoPath, "rev-parse", "--show-toplevel"]),
            .init(tool: "git", arguments: ["-C", repoPath, "worktree", "add", "-b", branch, worktree, "HEAD"]),
            .init(tool: "git", arguments: ["-C", repoPath, "check-ignore", "-q", ".claude/worktrees/x"]),
            .init(tool: "tmux", arguments: ["has-session", "-t", "=\(session)"]),
            .init(tool: "tmux", arguments: ["new-session", "-d", "-s", session, "-c", worktree, "-n", "Fix login"]
                + environment + ["-P", "-F", "#{window_id}"]),
            .init(tool: "tmux", arguments: ["send-keys", "-t", "@3", "-l", commandLine]),
            .init(tool: "tmux", arguments: ["send-keys", "-t", "@3", "Enter"]),
            .init(tool: "tmux", arguments: ["list-clients", "-t", "=\(session)", "-F", "#{client_name}"]),
        ]))
        outcomes.append(expectEqual("task launcher start: the card is working", started.card.status, .working))
        outcomes.append(expectEqual("task launcher start: implementer is stored", started.card.implementer, "claude"))
        outcomes.append(expectEqual("task launcher start: model is stored", started.card.model, "opus"))
        outcomes.append(expectEqual("task launcher start: effort is stored", started.card.effort, "high"))
        outcomes.append(expectEqual("task launcher start: reviewer is stored", started.card.reviewer, "Ana"))
        outcomes.append(expectEqual("task launcher start: worktree path is stored", started.card.worktree, worktree))
        outcomes.append(expectEqual("task launcher start: branch is stored", started.card.branch, branch))
        outcomes.append(expectEqual("task launcher start: tmux window id is stored", started.card.tmuxWindow, "@3"))
        outcomes.append(expectEqual("task launcher start: updated is the start time", started.card.updated, now))
        outcomes.append(expectEqual("task launcher start: the card on disk is the returned card",
                                    try store.read(id: task.id), started.card))
        outcomes.append(expectEqual("task launcher start: no client means needsAttach", started.needsAttach, true))
        outcomes.append(expectEqual("task launcher start: the tmux binary is returned", started.tmux, fakeTmuxURL))
        let prompt = TaskPrompt.text(task: task, options: options,
                                     worktree: TaskWorktree.Prepared(path: worktree, branch: branch), cliPath: cli)
        outcomes.append(expectEqual("task launcher start: the prompt file holds the prompt text",
                                    contents(promptURL), prompt))
        outcomes.append(expect("task launcher start: the prompt file is not listed as a task",
                               (try? store.list().tasks.map(\.id)) == [task.id]))

        // A second start is refused before any process starts.
        let before = created.calls.count
        outcomes.append(expectError("task launcher: a card that is not todo is refused",
                                    TaskError.invalidTransition(from: .working, to: .working)) {
            try launcher.start(taskID: task.id, repo: repo, options: options, cliPath: cli, now: now)
        })
        outcomes.append(expectEqual("task launcher: no process for a refused start", created.calls.count, before))

        // An unknown task is refused before any process starts.
        outcomes.append(expectError("task launcher: an unknown task is refused", TaskError.unknownTask("t20990101-000000-0000")) {
            try launcher.start(taskID: "t20990101-000000-0000", repo: repo, options: options, cliPath: cli, now: now)
        })

        // A failing new-window: the card stays todo, and the worktree is kept.
        let failing = try store.create(repoID: repo.id, title: "Other", now: now)
        let failingRunner = fakeAnswers(root: repoPath, isGit: true, sessionExists: true, windowFails: true)
        let failingLauncher = TaskLauncher(store: store, tmux: fakeTmuxURL, git: gitURL, runner: failingRunner)
        outcomes.append(expectError("task launcher: a failing new-window throws",
                                    TmuxError.commandFailed(step: "new-window", status: 1, stderr: "no room")) {
            try failingLauncher.start(taskID: failing.id, repo: repo, options: options, cliPath: cli, now: now)
        })
        let stillTodo = try store.read(id: failing.id)
        outcomes.append(expectEqual("task launcher: a failed start leaves the card todo", stillTodo.status, .todo))
        outcomes.append(expect("task launcher: a failed start has no window id", stillTodo.tmuxWindow == nil))
        outcomes.append(expect("task launcher: a failed start keeps the worktree folder",
                               exists(URL(fileURLWithPath: repoPath + "/.claude/worktrees/task-other-"
                                          + String(failing.id.suffix(4))))))
        outcomes.append(expectEqual("task launcher: nothing is typed after a failed new-window",
                                    failingRunner.calls.last?.arguments.first, "new-window"))

        // A folder that is not a git repository: no worktree, the window starts in the folder.
        let plainFolder = base.appendingPathComponent("Plain", isDirectory: true)
        try FileManager.default.createDirectory(at: plainFolder, withIntermediateDirectories: true)
        let plainRepo = Repo(id: "plain", name: "Plain", path: plainFolder.path)
        let plainTask = try store.create(repoID: plainRepo.id, title: "Plain task", now: now)
        let plainRunner = fakeAnswers(root: plainFolder.path, isGit: false, sessionExists: false, windowFails: false)
        let plainStarted = try TaskLauncher(store: store, tmux: fakeTmuxURL, git: gitURL, runner: plainRunner)
            .start(taskID: plainTask.id, repo: plainRepo, options: options, cliPath: cli, now: now)
        outcomes.append(expect("task launcher plain folder: no worktree and no branch are stored",
                               plainStarted.card.worktree == nil && plainStarted.card.branch == nil))
        outcomes.append(expect("task launcher plain folder: the window starts in the folder",
                               plainRunner.calls.contains { $0.tool == "tmux" && $0.arguments.contains(plainFolder.path) }))

        // The pane query: a card with a window reads its panes; without a window, or on a failed
        // query, it is nil.
        let paneRunner = fakeAnswers(root: repoPath, isGit: true, sessionExists: true, windowFails: false)
        let paneLauncher = TaskLauncher(store: store, tmux: fakeTmuxURL, git: gitURL, runner: paneRunner)
        outcomes.append(expectEqual("task launcher panes: the window's panes", try paneLauncher.panes(of: started.card), [36, 40]))
        outcomes.append(expect("task launcher panes: the query is list-panes on the window id",
                               paneRunner.calls == [.init(tool: "tmux", arguments: ["list-panes", "-t", "@3", "-F", "#{pane_id}"])]))
        outcomes.append(expectEqual("task launcher panes: a card without a window gives nil",
                                    try paneLauncher.panes(of: failing), nil))
        let closedRunner = RoutingRunner { _, _ in ProcessResult(status: 1, stdout: "", stderr: "can't find window") }
        let closedLauncher = TaskLauncher(store: store, tmux: fakeTmuxURL, git: gitURL, runner: closedRunner)
        outcomes.append(expectEqual("task launcher panes: a failed query is nil, not an error",
                                    try closedLauncher.panes(of: started.card), nil))
        return outcomes
    }
}
