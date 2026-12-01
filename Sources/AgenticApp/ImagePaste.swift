import AgenticCore
import AppKit
import MarkdownEngine

enum ImagePaste {
    enum Source {
        case file(URL)
        case imageData(Data)
    }

    static let textFlavors: [NSPasteboard.PasteboardType] = [.string, .html, .rtf, .rtfd]

    static func source(of pasteboard: NSPasteboard) -> Source? {
        if let url = PasteboardImageReader.imageFileURL(from: pasteboard) {
            return .file(url)
        }
        guard pasteboard.availableType(from: textFlavors) == nil,
              let data = PasteboardImageReader.imageData(from: pasteboard) else { return nil }
        return .imageData(data)
    }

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
