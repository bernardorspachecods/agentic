import AgenticCore
import AppKit
import MarkdownEngine

/// The one decision of which pastes become images. Every other paste is left to the engine's
/// own text and rich-text paste.
enum ImagePaste {
    enum Source {
        /// An image file copied in Finder.
        case file(URL)
        /// Image data with no text flavor, such as a screenshot.
        case imageData(Data)
    }

    /// Text and rich-text flavors. An image that comes with one of them (a web page, Notion) is text.
    static let textFlavors: [NSPasteboard.PasteboardType] = [.string, .html, .rtf, .rtfd]

    /// The image a paste carries, or nil when the paste is not an image paste.
    static func source(of pasteboard: NSPasteboard) -> Source? {
        if let url = PasteboardImageReader.imageFileURL(from: pasteboard) {
            return .file(url)
        }
        guard pasteboard.availableType(from: textFlavors) == nil,
              let data = PasteboardImageReader.imageData(from: pasteboard) else { return nil }
        return .imageData(data)
    }

    /// The Markdown for an image paste, after saving the image into the folder; nil when the paste is
    /// not an image paste, in which case `folder` is never called. Throws when the image cannot be saved.
    static func markdown(from pasteboard: NSPasteboard, into folder: () throws -> NotesFolder) throws -> String? {
        guard let source = source(of: pasteboard) else { return nil }
        let notesFolder = try folder()
        let path: String
        switch source {
        case .file(let url):
            path = try notesFolder.importImage(from: url)
        case .imageData(let data):
            path = try notesFolder.saveImage(data: data, fileExtension: "png")
        }
        return notesFolder.markdownImage(forRelativePath: path)
    }
}
