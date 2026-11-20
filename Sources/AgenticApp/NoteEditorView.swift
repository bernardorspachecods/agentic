import AgenticCore
import MarkdownEngine
import SwiftUI

/// The editor for one note. The configuration (text insets, image provider and formatting bus) and
/// the paste hook are set here and nowhere else.
struct NoteEditorView: View {
    @Binding var text: String
    let documentId: String
    @Binding var isFocused: Bool
    let model: NotesModel
    private let configuration: MarkdownEditorConfiguration

    init(model: NotesModel, text: Binding<String>, documentId: String, isFocused: Binding<Bool>) {
        self.model = model
        _text = text
        self.documentId = documentId
        _isFocused = isFocused
        configuration = Self.makeConfiguration(imageFolder: model.imageFolder)
    }

    var body: some View {
        NativeTextViewWrapper(
            text: $text,
            configuration: configuration,
            fontSize: DesignSystem.editorFontSize,
            documentId: documentId,
            isFocused: $isFocused,
            onPasteImage: { pasteboard in
                MainActor.assumeIsolated { model.markdownForPastedImage(pasteboard) }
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
