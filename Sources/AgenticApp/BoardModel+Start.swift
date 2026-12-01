import AgenticCore
import Foundation

extension BoardModel {
    enum StartRefusal: Error, Equatable {
        case folderMissing(String)
    }

    struct StartTarget: Sendable {
        let taskID: String
        let title: String
        let body: String
        let folder: String
    }

    var startTitle: String? {
        switch startItem {
        case .task(let task): task.title
        case .backlog(_, let entry): entry.heading
        case nil: nil
        }
    }

    func beginStart(_ item: BoardItem) {
        guard !isStarting else { return }
        startItem = item
    }

    func cancelStart() {
        guard !isStarting else { return }
        if startItem != nil { clearMessage() }
        startItem = nil
    }

    func startValues(visibility: UsageVisibility) -> BoardStartValues {
        BoardStartMemory.values(visibility: visibility)
    }

    func startSlot(_ slot: StartSlot, agent: TaskImplementer) -> RoleSlot {
        BoardStartMemory.slot(slot, agent: agent)
    }

    func startProblem(_ values: BoardStartValues) -> String? {
        do {
            _ = try values.launchOptions()
            return nil
        } catch {
            return BoardMessages.message(for: error)
        }
    }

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

    @discardableResult
    func runStart(_ item: BoardItem, options: TaskLaunchOptions, additionalText: String = "") async -> Bool {
        let placement = TerminalSettings.placement()
        let area = placement == .system ? nil : ITermPlacement.currentScreenArea()
        let size = TerminalSettings.current()
        return await launch(
            item, options: options, additionalText: additionalText, client: client,
            size: size, placement: placement, area: area
        )
    }

    private func launch(
        _ item: BoardItem, options: TaskLaunchOptions, additionalText: String, client: BkfClient,
        size: TerminalSize, placement: WindowPlacement, area: ScreenArea?
    ) async -> Bool {
        let outcome: BkfLaunchOutcome
        do {
            try Self.requireFolder(item.repoPath)
            BoardStartMemory.remember(options)
            let target = try await Task.detached { try Self.target(for: item, client: client) }.value
            let session = try await Task.detached { try client.sessionName(forRepoAt: target.folder) }.value
            await RepoSessionFlow.bringDisplayedWindowForward(session: session)
            outcome = try await Task.detached {
                try Self.launchTask(target, options: options, additionalText: additionalText, client: client, size: size)
            }.value
        } catch {
            report(BoardMessages.message(for: error))
            return false
        }
        do {
            if let problem = try await RepoSessionFlow.attachWindow(
                session: outcome.session, needsAttach: outcome.needsAttach, placement: placement, area: area
            ) {
                report(problem)
            }
        } catch {
            report(BoardMessages.message(for: error))
        }
        return true
    }

    nonisolated private static func target(for item: BoardItem, client: BkfClient) throws -> StartTarget {
        switch item {
        case .task(let task):
            return StartTarget(taskID: task.id, title: task.title, body: task.body, folder: task.repo)
        case .backlog(let path, let entry):
            let task = try client.create(
                repoPath: path, title: entry.heading, body: entry.body, source: entry.key, kind: .task
            )
            return StartTarget(taskID: task.id, title: entry.heading, body: entry.body, folder: path)
        }
    }

    nonisolated private static func launchTask(
        _ target: StartTarget, options: TaskLaunchOptions, additionalText: String, client: BkfClient, size: TerminalSize
    ) throws -> BkfLaunchOutcome {
        let images = Self.promptImagePaths(in: target.body + "\n" + additionalText, folder: target.folder)
        let prompt = TaskPrompt.text(
            title: target.title, body: target.body,
            sessionRole: options.sessionRole, other: options.other, mode: options.mode,
            extraText: additionalText, images: images
        )
        let promptFile = FileManager.default.temporaryDirectory
            .appendingPathComponent("agentic-prompt-\(UUID().uuidString).md")
        try Data(prompt.utf8).write(to: promptFile)
        defer { try? FileManager.default.removeItem(at: promptFile) }
        return try client.launch(BkfLaunchRequest(
            agent: BkfAgent.agent(for: options.session.agent), dir: target.folder, task: target.taskID,
            promptFile: promptFile.path, model: options.session.model, effort: options.session.effort,
            reviewer: options.reviewerLine, size: size,
            remoteControl: options.launchesWithRemoteControl
        ))
    }

    nonisolated static func requireFolder(_ path: String) throws {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory), isDirectory.boolValue else {
            throw StartRefusal.folderMissing(path)
        }
    }
}
