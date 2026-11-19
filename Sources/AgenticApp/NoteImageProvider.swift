import AgenticCore
import AppKit
import MarkdownEngine

/// Loads the image a Markdown reference points to, resolved inside the notes folder.
struct NoteImageProvider: EmbeddedImageProvider {
    let folder: NotesFolder

    func image(for reference: EmbeddedImageRequest) -> NSImage? {
        guard let url = folder.imageURL(forReference: reference.name) else { return nil }
        return NSImage(contentsOf: url)
    }

    /// Changes when the files in `assets/` change, so a pasted image shows at once.
    func fingerprint() -> AnyHashable {
        AnyHashable(folder.assetNames())
    }
}
