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
        await runLaunch(folder: target.folder, remember: { NewTaskMemory.remember(options) }) {
            try Self.taskRequest(target, options: options, size: $0)
        }
    }

    func runLaunch(
        folder: String, remember: () -> Void,
        request: @escaping @Sendable (TerminalSize) throws -> BkfLaunchRequest
    ) async -> Bool {
        let arrange = TerminalSettings.newWindowArrange(repoFolders: availableRepos.map(\.path))
        let size = TerminalSettings.current()
        let client = self.client
        do {
            try Self.requireFolder(folder)
            remember()
            _ = try await RepoSessionFlow.open(folder: folder, client: client, arrange: arrange) {
                try client.launch(request(size))
            }
            return true
        } catch {
            report(NewTaskMessages.message(for: error))
            return false
        }
    }

    nonisolated private static func taskRequest(
        _ target: StartTarget, options: TaskLaunchOptions, size: TerminalSize
    ) throws -> BkfLaunchRequest {
        let images = Self.promptImagePaths(in: target.body, folder: target.folder)
        let prompt = TaskPrompt.text(
            heading: target.heading, body: target.body,
            mode: options.mode, images: images
        )
        let promptFile = FileManager.default.temporaryDirectory
            .appendingPathComponent("agentic-prompt-\(UUID().uuidString).md")
        try Data(prompt.utf8).write(to: promptFile)
        return BkfLaunchRequest(
            agent: BkfAgent.agent(for: options.session.agent), dir: target.folder, title: target.name,
            worktree: .new, promptFile: promptFile.path, model: options.session.model,
            effort: options.session.effort, size: size, remoteControl: options.launchesWithRemoteControl
        )
    }

    nonisolated static func requireFolder(_ path: String) throws {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory), isDirectory.boolValue else {
            throw StartRefusal.folderMissing(path)
        }
    }
}
