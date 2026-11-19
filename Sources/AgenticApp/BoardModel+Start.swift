import AgenticCore
import Foundation

/// The Start Task flow of the board: the sheet's intents and the launch of a to-do. A backlog entry
/// first becomes a stored task, so a failed launch never loses it. The launch steps shared with Open
/// Claude are in `RepoSessionFlow`. Views only render `startItem` and send the sheet's intents here.
extension BoardModel {
    /// The refusals that stop a start before anything runs. Each has its message in `BoardMessages`.
    enum StartRefusal: Error, Equatable {
        case unknownRepo
        case folderMissing(String)
        case cliMissing
    }

    /// The path of the agent CLI bundled with the app; the build script copies it there.
    nonisolated static var taskCLIURL: URL {
        Bundle.main.bundleURL.appendingPathComponent("Contents/MacOS/agentic-task")
    }

    /// The title of the to-do the sheet is open for.
    var startTitle: String? {
        switch startItem {
        case .task(let card): card.title
        case .backlog(_, let entry): entry.heading
        case nil: nil
        }
    }

    /// Opens the Start Task sheet for a to-do.
    func beginStart(_ item: BoardItem) {
        guard !isStarting else { return }
        startItem = item
    }

    /// Closes the sheet without starting anything. A start that runs cannot be cancelled.
    func cancelStart() {
        guard !isStarting else { return }
        startItem = nil
    }

    /// The values the sheet shows for `implementer`: its last values used, else the defaults.
    func startValues(for implementer: TaskImplementer) -> BoardStartValues {
        BoardStartMemory.values(for: implementer)
    }

    /// The agent the sheet opens with: the one that started the last task.
    var lastStartImplementer: TaskImplementer {
        BoardStartMemory.lastImplementer()
    }

    /// The reason the values cannot start, shown under the sheet's fields; nil when Start may run.
    func startProblem(_ values: BoardStartValues) -> String? {
        do {
            _ = try values.launchOptions()
            return nil
        } catch {
            return BoardMessages.message(for: error)
        }
    }

    /// The sheet's Start: starts the to-do the sheet is open for. The sheet closes when the start ends,
    /// and any failure is shown as the board's alert; the to-do then stays in "To-do".
    func start(_ values: BoardStartValues) {
        guard let item = startItem, !isStarting, let options = try? values.launchOptions() else { return }
        // Read at the click: the screen under the pointer, and the owner's placement and size.
        let placement = TerminalSettings.placement()
        let area = placement == .system ? nil : ITermPlacement.currentScreenArea()
        let size = TerminalSettings.current()
        let repos = reposProvider()
        let store = self.store
        isStarting = true
        Task {
            await launch(item, options: options, repos: repos, store: store, size: size, placement: placement, area: area)
            isStarting = false
            startItem = nil
            await reload()
        }
    }

    /// Refuses or runs the start. Every failure becomes the board's message; nothing is thrown.
    private func launch(
        _ item: BoardItem, options: TaskLaunchOptions, repos: [Repo], store: TaskStore,
        size: TerminalSize, placement: WindowPlacement, area: ScreenArea?
    ) async {
        do {
            let repo = try Self.startableRepo(for: item, in: repos)
            BoardStartMemory.remember(options)
            let taskID = try await Task.detached { try Self.storedTaskID(for: item, store: store) }.value
            await RepoSessionFlow.bringDisplayedWindowForward(repo)
            let cliPath = Self.taskCLIURL.path
            let outcome = try await Task.detached {
                try Self.startOnTmux(
                    taskID: taskID, repo: repo, options: options, cliPath: cliPath, size: size, store: store
                )
            }.value
            if let problem = try await RepoSessionFlow.attachWindow(
                tmux: outcome.tmux, repo: repo, needsAttach: outcome.needsAttach, placement: placement, area: area
            ) {
                report(problem)
            }
        } catch {
            report(BoardMessages.message(for: error))
        }
    }

    /// The repo the to-do belongs to, when it may start now: listed, its folder present, and the CLI bundled.
    nonisolated private static func startableRepo(for item: BoardItem, in repos: [Repo]) throws -> Repo {
        let repoID: String
        switch item {
        case .task(let card): repoID = card.repoID
        case .backlog(let id, _): repoID = id
        }
        guard let repo = repos.first(where: { $0.id == repoID }) else { throw StartRefusal.unknownRepo }
        guard repo.isAvailable else { throw StartRefusal.folderMissing(repo.path) }
        guard FileManager.default.isExecutableFile(atPath: taskCLIURL.path) else { throw StartRefusal.cliMissing }
        return repo
    }

    /// The stored task the start runs on: a to-do is used as it is; a backlog entry becomes a new to-do
    /// with its heading, body and key as the source, so the entry leaves the board.
    nonisolated private static func storedTaskID(for item: BoardItem, store: TaskStore) throws -> String {
        switch item {
        case .task(let card):
            return card.id
        case .backlog(let repoID, let entry):
            let card = try store.create(repoID: repoID, title: entry.heading, body: entry.body, source: entry.key, now: Date())
            return card.id
        }
    }

    /// Runs the Core launch: the worktree, the prompt, the tmux window and the `start` transition.
    nonisolated private static func startOnTmux(
        taskID: String, repo: Repo, options: TaskLaunchOptions, cliPath: String, size: TerminalSize, store: TaskStore
    ) throws -> TaskStartOutcome {
        guard let tmux = TmuxLocator.find() else { throw LaunchFailure.tmuxNotFound }
        return try TaskLauncher(store: store, tmux: tmux, size: size).start(
            taskID: taskID, repo: repo, options: options, cliPath: cliPath, now: Date()
        )
    }
}
