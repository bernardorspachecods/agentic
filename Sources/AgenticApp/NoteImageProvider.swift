import AgenticCore
import AppKit
import MarkdownEngine

struct NoteImageProvider: EmbeddedImageProvider {
    let folder: NotesFolder

    func image(for reference: EmbeddedImageRequest) -> NSImage? {
        guard let url = folder.imageURL(forReference: reference.name) else { return nil }
        return NSImage(contentsOf: url)
    }

    func fingerprint() -> AnyHashable {
        AnyHashable([folder.root.path] + folder.assetNames())
    }
}
