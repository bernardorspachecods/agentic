import AgenticCore
import Foundation

extension BoardModel {
    enum StartRefusal: Error, Equatable {
        case folderMissing(String)
    }

    struct StartTarget: Sendable {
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
        await runStart(Self.target(for: item), options: options, additionalText: additionalText)
    }

    @discardableResult
    func runStart(_ target: StartTarget, options: TaskLaunchOptions, additionalText: String = "") async -> Bool {
        let placement = TerminalSettings.placement()
        let area = placement == .system ? nil : ITermPlacement.currentScreenArea()
        let size = TerminalSettings.current()
        return await launch(
            target, options: options, additionalText: additionalText, client: client,
            size: size, placement: placement, area: area
        )
    }

    private func launch(
        _ target: StartTarget, options: TaskLaunchOptions, additionalText: String, client: BkfClient,
        size: TerminalSize, placement: WindowPlacement, area: ScreenArea?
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
                session: outcome.session, needsAttach: outcome.needsAttach, placement: placement, area: area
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
            StartTarget(title: task.title, body: task.body, folder: task.repo)
        case .backlog(let path, let entry):
            StartTarget(title: entry.heading, body: entry.body, folder: path)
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
        return try client.launch(BkfLaunchRequest(
            agent: BkfAgent.agent(for: options.session.agent), dir: target.folder, title: target.title,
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
