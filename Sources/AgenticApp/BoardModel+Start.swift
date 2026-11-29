import AgenticCore
import Foundation

/// The Start Task flow of the board: the sheet's intents and the start of a to-do through `bkf`. A backlog
/// entry first becomes a stored task through `bkf task new`, so a failed launch never loses it. The Add To-do
/// sheet's Start choice creates its to-do in `BoardModel.addTask` and then runs `runStart` too. The launch
/// steps shared with Open Claude are in `RepoSessionFlow`. Views only render `startItem` and send the
/// sheets' intents here.
extension BoardModel {
    /// The refusals that stop a start before anything runs. Each has its message in `BoardMessages`.
    enum StartRefusal: Error, Equatable {
        case folderMissing(String)
    }

    /// What a start runs on: the stored task's id and text, and the folder its session opens in.
    struct StartTarget: Sendable {
        let taskID: String
        let title: String
        let body: String
        let source: String?
        let folder: String
    }

    /// The title of the to-do the sheet is open for.
    var startTitle: String? {
        switch startItem {
        case .task(let task): task.title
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

    /// The values the sheet opens with: the last values used, else the defaults.
    func startValues() -> BoardStartValues {
        BoardStartMemory.values()
    }

    /// The slot's values when its agent changes: the model and effort last used with that agent.
    func startSlot(_ slot: StartSlot, agent: TaskImplementer) -> RoleSlot {
        BoardStartMemory.slot(slot, agent: agent)
    }

    /// The reason the Start choice of the Add To-do sheet cannot start yet: the values' reason, else a description
    /// that gives no title. Nil when the to-do can be added and started.
    func addStartProblem(body: String, values: BoardStartValues) -> String? {
        if let problem = startProblem(values) { return problem }
        return TaskTitle.fromSelection(body) == nil ? Strings.startNeedsDescription : nil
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

    /// The sheet's Start: starts the to-do the sheet is open for, with `additionalText` added to its prompt (never
    /// stored). The sheet closes when the start ends, and any failure is shown as the board's alert; the to-do then
    /// stays in "To-do".
    func start(_ values: BoardStartValues, additionalText: String) {
        guard let item = startItem, !isStarting, let options = try? values.launchOptions() else { return }
        isStarting = true
        Task {
            await runStart(item, options: options, additionalText: additionalText)
            isStarting = false
            startItem = nil
            await refreshAfterGesture()
        }
    }

    /// Runs the launch of `item` with `options`: the Start Task sheet's Start and the Add To-do sheet's Start
    /// both run it. `additionalText` goes into the prompt only; the Add To-do sheet passes none. The screen under
    /// the pointer and the owner's placement and size are read here. Every failure becomes the board's message;
    /// nothing is thrown.
    func runStart(_ item: BoardItem, options: TaskLaunchOptions, additionalText: String = "") async {
        let placement = TerminalSettings.placement()
        let area = placement == .system ? nil : ITermPlacement.currentScreenArea()
        let size = TerminalSettings.current()
        await launch(
            item, options: options, additionalText: additionalText, client: client,
            size: size, placement: placement, area: area
        )
    }

    /// Refuses or runs the start. Every failure becomes the board's message; nothing is thrown.
    private func launch(
        _ item: BoardItem, options: TaskLaunchOptions, additionalText: String, client: BkfClient,
        size: TerminalSize, placement: WindowPlacement, area: ScreenArea?
    ) async {
        do {
            try Self.requireFolder(item.repoPath)
            BoardStartMemory.remember(options)
            let target = try await Task.detached { try Self.target(for: item, client: client) }.value
            let session = try await Task.detached { try client.sessionName(forRepoAt: target.folder) }.value
            await RepoSessionFlow.bringDisplayedWindowForward(session: session)
            let outcome = try await Task.detached {
                try Self.launchTask(target, options: options, additionalText: additionalText, client: client, size: size)
            }.value
            if let problem = try await RepoSessionFlow.attachWindow(
                session: outcome.session, needsAttach: outcome.needsAttach, placement: placement, area: area
            ) {
                report(problem)
            }
        } catch {
            report(BoardMessages.message(for: error))
        }
    }

    /// The stored task the start runs on: a to-do is used as it is; a backlog entry becomes a new task
    /// through `bkf task new`, with its heading, body and key as the source, so the entry leaves the board.
    nonisolated private static func target(for item: BoardItem, client: BkfClient) throws -> StartTarget {
        switch item {
        case .task(let task):
            return StartTarget(taskID: task.id, title: task.title, body: task.body, source: task.source, folder: task.repo)
        case .backlog(let path, let entry):
            let task = try client.create(
                repoPath: path, title: entry.heading, body: entry.body, source: entry.key, kind: .task
            )
            return StartTarget(taskID: task.id, title: entry.heading, body: entry.body, source: entry.key, folder: path)
        }
    }

    /// Writes the prompt to a temporary file, runs `bkf launch` with it and removes the file after the call.
    nonisolated private static func launchTask(
        _ target: StartTarget, options: TaskLaunchOptions, additionalText: String, client: BkfClient, size: TerminalSize
    ) throws -> BkfLaunchOutcome {
        let prompt = TaskPrompt.text(
            title: target.title, body: target.body, source: target.source,
            sessionRole: options.sessionRole, other: options.other, mode: options.mode,
            extraText: additionalText
        )
        let promptFile = FileManager.default.temporaryDirectory
            .appendingPathComponent("agentic-prompt-\(UUID().uuidString).md")
        try Data(prompt.utf8).write(to: promptFile)
        defer { try? FileManager.default.removeItem(at: promptFile) }
        return try client.launch(BkfLaunchRequest(
            agent: agent(for: options.session.agent), dir: target.folder, task: target.taskID,
            promptFile: promptFile.path, model: options.session.model, effort: options.session.effort,
            reviewer: options.reviewerLine, size: size,
            remoteControl: options.launchesWithRemoteControl
        ))
    }

    /// The `bkf` agent name of an implementer.
    nonisolated static func agent(for implementer: TaskImplementer) -> BkfAgent {
        switch implementer {
        case .claude: .claude
        case .codex: .codex
        }
    }

    /// Throws `folderMissing` when `path` is not an existing folder.
    nonisolated private static func requireFolder(_ path: String) throws {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory), isDirectory.boolValue else {
            throw StartRefusal.folderMissing(path)
        }
    }
}
