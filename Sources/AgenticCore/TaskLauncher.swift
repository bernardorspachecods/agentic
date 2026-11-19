import Foundation

/// What a start made: the card now `working`, whether the task's tmux window needs an attach, and
/// the tmux binary that was used.
public struct TaskStartOutcome: Equatable, Sendable {
    public let card: TaskCard
    public let needsAttach: Bool
    public let tmux: URL

    public init(card: TaskCard, needsAttach: Bool, tmux: URL) {
        self.card = card
        self.needsAttach = needsAttach
        self.tmux = tmux
    }
}

/// Starts one task: its worktree, its prompt file, its tmux window in the repo's session, and then
/// the `start` transition on the card. Every git and tmux call goes through `runner` as an argument
/// array. A failure at any step leaves the card `todo` and throws; a worktree already created is
/// never removed, so a later start reuses it.
public struct TaskLauncher: Sendable {
    public let store: TaskStore
    public let tmux: URL
    public let git: URL
    /// Used only when the task's session is created. Nil leaves tmux's own default size.
    public let size: TerminalSize?
    let runner: any ProcessRunning

    public init(
        store: TaskStore,
        tmux: URL,
        git: URL = URL(fileURLWithPath: "/usr/bin/git"),
        size: TerminalSize? = nil,
        runner: any ProcessRunning = FoundationProcessRunner()
    ) {
        self.store = store
        self.tmux = tmux
        self.git = git
        self.size = size
        self.runner = runner
    }

    /// Starts the task `taskID` of `repo` with `options`. Order: the card is read and refused unless it
    /// is `todo`; the worktree is prepared (or the repo folder is used); the prompt is written
    /// atomically to `<store directory>/<id>.prompt.md`; the task window opens with the environment
    /// `AGENTIC_TASK` and `AGENTIC_TASKS_DIR`; the card takes the `start` transition with the window id.
    public func start(
        taskID: String, repo: Repo, options: TaskLaunchOptions, cliPath: String, now: Date
    ) throws -> TaskStartOutcome {
        let card = try store.read(id: taskID)
        guard card.status == .todo else {
            throw TaskError.invalidTransition(from: card.status, to: .working)
        }
        let prepared = try TaskWorktree(git: git, runner: runner).prepare(repoPath: repo.path, task: card)
        let promptURL = store.directory.appendingPathComponent(taskID + ".prompt.md")
        let prompt = TaskPrompt.text(task: card, options: options, worktree: prepared, cliPath: cliPath)
        try FileManager.default.createDirectory(at: store.directory, withIntermediateDirectories: true)
        try Data(prompt.utf8).write(to: promptURL, options: .atomic)
        let window = try launcher().openTaskWindow(
            session: repo.sessionName,
            directory: prepared?.path ?? repo.path,
            windowName: card.title,
            environment: ["AGENTIC_TASK": taskID, "AGENTIC_TASKS_DIR": store.directory.path],
            command: TaskCommandLine.build(options: options, promptFile: promptURL.path)
        )
        let started = try store.update(id: taskID, now: now) { task in
            try task.start(
                implementer: options.implementer.rawValue,
                model: options.model,
                effort: options.effort,
                reviewer: options.reviewer.isEmpty ? nil : options.reviewer,
                worktree: prepared?.path,
                branch: prepared?.branch,
                tmuxWindow: window.windowID
            )
        }
        return TaskStartOutcome(card: started, needsAttach: window.needsAttach, tmux: tmux)
    }

    /// The pane numbers of the task's window, or nil when the card has no window or the query fails
    /// (a closed window is not an error). Read only.
    public func panes(of card: TaskCard) throws -> [Int]? {
        guard let window = card.tmuxWindow else { return nil }
        return try? launcher().paneNumbers(window: window)
    }

    // MARK: - Private

    /// The tmux launcher on the default server, with the task session's size.
    private func launcher() -> TmuxLauncher {
        TmuxLauncher(tmux: tmux, command: "", size: size, runner: runner)
    }
}
