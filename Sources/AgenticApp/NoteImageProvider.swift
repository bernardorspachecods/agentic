import AgenticCore
import AppKit
import MarkdownEngine

/// Loads the image a Markdown reference points to, resolved inside the folder of the note's repo.
struct NoteImageProvider: EmbeddedImageProvider {
    let folder: NotesFolder

    func image(for reference: EmbeddedImageRequest) -> NSImage? {
        guard let url = folder.imageURL(forReference: reference.name) else { return nil }
        return NSImage(contentsOf: url)
    }

    /// Changes when the files in the images folder change, so a pasted image shows at once, and when
    /// the folder is another repo's, so a switch between notes of two repos never keeps the old provider.
    func fingerprint() -> AnyHashable {
        AnyHashable([folder.root.path] + folder.assetNames())
    }
}
