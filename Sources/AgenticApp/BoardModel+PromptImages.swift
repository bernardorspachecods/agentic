import AgenticCore
import AppKit
import Foundation

extension BoardModel {
    nonisolated static func promptImagePaths(in text: String, folder: String) -> [String] {
        PromptImages.paths(in: text, root: URL(fileURLWithPath: folder))
            .filter { FileManager.default.fileExists(atPath: $0) }
    }

    func repoPath(id: String?) -> String? {
        guard let id else { return nil }
        return reposProvider().first(where: { $0.id == id })?.path
    }

    func folderPath(for target: AddRepoTarget?) -> String? {
        switch target {
        case .listed(let id): repoPath(id: id)
        case .folder(let path): path
        case nil: nil
        }
    }

    var startFolder: String? {
        switch startItem {
        case .task(let task): task.repo
        case .backlog(let path, _): path
        case nil: nil
        }
    }

    func pastedImageMarkdown(_ pasteboard: NSPasteboard, folder: String?) -> String? {
        guard let folder else { return nil }
        let root = URL(fileURLWithPath: folder, isDirectory: true)
        let notes = NotesFolder(root: root, scheme: .repoNotes)
        do {
            guard let markdown = try ImagePaste.markdown(from: pasteboard, into: { notes }) else { return nil }
            return PromptImages.absolutized(markdown, root: root)
        } catch {
            report(Strings.imageSaveFailed)
            return ""
        }
    }

    func addImagePaths(details: String, target: AddRepoTarget?) -> [String] {
        guard let folder = folderPath(for: target) else { return [] }
        return Self.promptImagePaths(in: details, folder: folder)
    }

    func startImagePaths(additionalText: String) -> [String] {
        switch startItem {
        case .task(let task):
            return Self.promptImagePaths(in: task.body + "\n" + additionalText, folder: task.repo)
        case .backlog(let path, let entry):
            return Self.promptImagePaths(in: entry.body + "\n" + additionalText, folder: path)
        case nil:
            return []
        }
    }
}
