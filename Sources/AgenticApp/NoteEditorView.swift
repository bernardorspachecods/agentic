import MarkdownEngine
import SwiftUI

/// The editor for one note. The configuration (text insets, image provider, formatting bus and
/// paste hook) is set here and nowhere else.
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
        configuration = Self.makeConfiguration(imageProvider: model.imageProvider)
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

    private static func makeConfiguration(imageProvider: NoteImageProvider) -> MarkdownEditorConfiguration {
        var configuration = MarkdownEditorConfiguration.default
        configuration.textInsets = TextInsets(
            horizontal: DesignSystem.editorHorizontalInset,
            vertical: DesignSystem.editorVerticalInset
        )
        configuration.services = MarkdownEditorServices(
            images: imageProvider,
            bus: MarkdownEditorBus(
                applyBoldRequest: FormatRequest.bold,
                applyHeadingRequest: FormatRequest.heading
            )
        )
        return configuration
    }
}
