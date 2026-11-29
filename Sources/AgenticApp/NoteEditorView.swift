import AgenticCore
import MarkdownEngine
import SwiftUI

/// The editor for one Markdown document. Its configuration (text insets, image provider and formatting
/// bus) is built here and nowhere else. The caller supplies the folder that images are saved in and the
/// paste hook, so any section can reuse the editor.
struct NoteEditorView: View {
    @Binding var text: String
    let documentId: String
    @Binding var isFocused: Bool
    /// The folder that embedded images are read from; nil leaves images unresolved.
    let imageFolder: NotesFolder?
    /// Called for a paste; returns the Markdown to insert, or nil to let the editor paste the text as usual.
    let onPasteImage: @MainActor (NSPasteboard) -> String?
    private let configuration: MarkdownEditorConfiguration

    init(
        text: Binding<String>,
        documentId: String,
        isFocused: Binding<Bool>,
        imageFolder: NotesFolder?,
        onPasteImage: @escaping @MainActor (NSPasteboard) -> String?
    ) {
        _text = text
        self.documentId = documentId
        _isFocused = isFocused
        self.imageFolder = imageFolder
        self.onPasteImage = onPasteImage
        configuration = Self.makeConfiguration(imageFolder: imageFolder)
    }

    var body: some View {
        NativeTextViewWrapper(
            text: $text,
            configuration: configuration,
            fontSize: DesignSystem.editorFontSize,
            documentId: documentId,
            isFocused: $isFocused,
            onPasteImage: { pasteboard in
                MainActor.assumeIsolated { onPasteImage(pasteboard) }
            }
        )
    }

    private static func makeConfiguration(imageFolder: NotesFolder?) -> MarkdownEditorConfiguration {
        var configuration = MarkdownEditorConfiguration.default
        configuration.textInsets = TextInsets(
            horizontal: DesignSystem.editorHorizontalInset,
            vertical: DesignSystem.editorVerticalInset
        )
        let bus = MarkdownEditorBus(
            applyBoldRequest: FormatRequest.bold,
            applyHeadingRequest: FormatRequest.heading,
            findClearHighlights: FindRequest.clear,
            findQuery: FindRequest.query
        )
        if let imageFolder {
            configuration.services = MarkdownEditorServices(images: NoteImageProvider(folder: imageFolder), bus: bus)
        } else {
            configuration.services = MarkdownEditorServices(bus: bus)
        }
        return configuration
    }
}
