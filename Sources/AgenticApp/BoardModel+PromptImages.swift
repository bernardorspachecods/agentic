import AgenticCore
import AppKit
import Foundation

/// The images a to-do's prompt lists, found the same way for the sheets' thumbnails and for the launch, so the
/// thumbnails show exactly what the session gets.
extension BoardModel {
    /// The images of `text` resolved against the repo's `folder`, keeping those that exist.
    nonisolated static func promptImagePaths(in text: String, folder: String) -> [String] {
        PromptImages.paths(in: text, root: URL(fileURLWithPath: folder))
            .filter { FileManager.default.fileExists(atPath: $0) }
    }

    /// The path of the repo with `id`, nil when no repo has it or none is chosen.
    func repoPath(id: String?) -> String? {
        guard let id else { return nil }
        return reposProvider().first(where: { $0.id == id })?.path
    }

    /// The folder the Start Task sheet's to-do belongs to: its repo, or the backlog entry's path.
    var startFolder: String? {
        switch startItem {
        case .task(let task): task.repo
        case .backlog(let path, _): path
        case nil: nil
        }
    }

    /// The Markdown for an image paste in a board sheet: the image is saved into `folder`'s notes assets (the same
    /// folder notes use) and referenced by its absolute path. Nil when there is no folder or the paste is not an
    /// image, so the text pastes as usual. Empty when saving fails: the error is shown and nothing is inserted.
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

    /// The images of the Add To-do sheet's description, resolved against the repo chosen in the sheet.
    func addImagePaths(details: String, repoID: String?) -> [String] {
        guard let folder = repoPath(id: repoID) else { return [] }
        return Self.promptImagePaths(in: details, folder: folder)
    }

    /// The images of the Start Task sheet: those of the to-do's body and the additional text, resolved against
    /// the to-do's repo, which are the images the prompt will list.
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
