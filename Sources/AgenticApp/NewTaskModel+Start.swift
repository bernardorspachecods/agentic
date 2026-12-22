import AgenticCore
import Foundation

extension NewTaskModel {
    enum StartRefusal: Error, Equatable {
        case folderMissing(String)
    }

    struct StartTarget: Sendable {
        let name: String
        let heading: String?
        let body: String
        let folder: String
    }

    func startSlot(_ slot: StartSlot, agent: TaskImplementer) -> RoleSlot {
        NewTaskMemory.slot(slot, agent: agent)
    }

    func startProblem(_ values: NewTaskStartValues) -> String? {
        do {
            _ = try values.launchOptions()
            return nil
        } catch {
            return NewTaskMessages.message(for: error)
        }
    }

    func runStart(_ target: StartTarget, options: TaskLaunchOptions) async -> Bool {
        let arrange = TerminalSettings.newWindowArrange(repoFolders: availableRepos.map(\.path))
        let size = TerminalSettings.current()
        return await launch(
            target, options: options, client: client, size: size, arrange: arrange
        )
    }

    private func launch(
        _ target: StartTarget, options: TaskLaunchOptions, client: BkfClient,
        size: TerminalSize, arrange: NewWindowArrange
    ) async -> Bool {
        do {
            try Self.requireFolder(target.folder)
            NewTaskMemory.remember(options)
            _ = try await RepoSessionFlow.open(folder: target.folder, client: client, arrange: arrange) {
                try Self.launchTask(target, options: options, client: client, size: size)
            }
            return true
        } catch {
            report(NewTaskMessages.message(for: error))
            return false
        }
    }

    nonisolated private static func launchTask(
        _ target: StartTarget, options: TaskLaunchOptions, client: BkfClient, size: TerminalSize
    ) throws -> BkfLaunchOutcome {
        let images = Self.promptImagePaths(in: target.body, folder: target.folder)
        let prompt = TaskPrompt.text(
            heading: target.heading, body: target.body,
            mode: options.mode, images: images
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
