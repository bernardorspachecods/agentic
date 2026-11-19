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
}
