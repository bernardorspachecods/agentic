import AgenticCore
import Foundation

extension BoardModel {
    enum StartRefusal: Error, Equatable {
        case folderMissing(String)
    }

    struct StartTarget: Sendable {
        let name: String
        let heading: String?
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
        await runStart(Self.target(for: item), options: options, additionalText: additionalText)
    }

    @discardableResult
    func runStart(_ target: StartTarget, options: TaskLaunchOptions, additionalText: String = "") async -> Bool {
        let arrange = TerminalSettings.newWindowArrange(repoFolders: availableRepos.map(\.path))
        let size = TerminalSettings.current()
        return await launch(
            target, options: options, additionalText: additionalText, client: client,
            size: size, arrange: arrange
        )
    }

    private func launch(
        _ target: StartTarget, options: TaskLaunchOptions, additionalText: String, client: BkfClient,
        size: TerminalSize, arrange: NewWindowArrange
    ) async -> Bool {
        let outcome: BkfLaunchOutcome
        do {
            try Self.requireFolder(target.folder)
            BoardStartMemory.remember(options)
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
                session: outcome.session, needsAttach: outcome.needsAttach, arrange: arrange
            ) {
                report(problem)
            }
        } catch {
            report(BoardMessages.message(for: error))
        }
        return true
    }

    nonisolated private static func target(for item: BoardItem) -> StartTarget {
        switch item {
        case .task(let task):
            StartTarget(name: task.title, heading: task.title, body: task.body, folder: task.repo)
        case .backlog(let path, let entry):
            StartTarget(name: entry.heading, heading: entry.heading, body: entry.body, folder: path)
        }
    }

    nonisolated private static func launchTask(
        _ target: StartTarget, options: TaskLaunchOptions, additionalText: String, client: BkfClient, size: TerminalSize
    ) throws -> BkfLaunchOutcome {
        let images = Self.promptImagePaths(in: target.body + "\n" + additionalText, folder: target.folder)
        let prompt = TaskPrompt.text(
            heading: target.heading, body: target.body,
            mode: options.mode,
            extraText: additionalText, images: images
        )
        let promptFile = FileManager.default.temporaryDirectory
            .appendingPathComponent("agentic-prompt-\(UUID().uuidString).md")
        try Data(prompt.utf8).write(to: promptFile)
        return try client.launch(BkfLaunchRequest(
            agent: BkfAgent.agent(for: options.session.agent), dir: target.folder, title: target.name,
            newWorktree: true, promptFile: promptFile.path, model: options.session.model,
            effort: options.session.effort, size: size, remoteControl: options.launchesWithRemoteControl
        ))
    }

    nonisolated static func requireFolder(_ path: String) throws {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory), isDirectory.boolValue else {
            throw StartRefusal.folderMissing(path)
        }
    }
}
