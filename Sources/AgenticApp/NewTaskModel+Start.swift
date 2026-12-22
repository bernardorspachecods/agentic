import AgenticCore
import Foundation

extension NewTaskModel {
    enum StartRefusal: Error, Equatable {
        case folderMissing(String)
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

    func runStart(folder: String, body: String, options: TaskLaunchOptions) async -> Bool {
        let arrange = TerminalSettings.newWindowArrange(repoFolders: availableRepos.map(\.path))
        let size = TerminalSettings.current()
        let description = Self.writtenDescription(body)
        let client = self.client
        do {
            NewTaskMemory.remember(options)
            _ = try await RepoSessionFlow.open(folder: folder, client: client, arrange: arrange) {
                let images = Self.promptImagePaths(in: description ?? "", folder: folder)
                let promptFile = try options.prompt(description: description, images: images).map(Self.writePrompt)
                return try client.launch(options.request(
                    folder: folder, title: description.flatMap(Self.sessionTitle), promptFile: promptFile, size: size
                ))
            }
            return true
        } catch {
            report(NewTaskMessages.message(for: error))
            return false
        }
    }

    nonisolated private static func writePrompt(_ prompt: String) throws -> String {
        let file = FileManager.default.temporaryDirectory
            .appendingPathComponent("agentic-prompt-\(UUID().uuidString).md")
        try Data(prompt.utf8).write(to: file)
        return file.path
    }

    nonisolated static func requireFolder(_ path: String) throws {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory), isDirectory.boolValue else {
            throw StartRefusal.folderMissing(path)
        }
    }
}
