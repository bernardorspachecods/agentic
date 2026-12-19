import AgenticCore
import MarkdownEngine
import SwiftUI

struct NoteEditorView: View {
    @Binding var text: String
    let documentId: String
    @Binding var isFocused: Bool
    let imageFolder: NotesFolder?
    let onPasteImage: @MainActor (NSPasteboard) -> String?
    let onSelectionAction: ((AddTaskChoice, String, NSRange) -> Void)?
    private let configuration: MarkdownEditorConfiguration

    init(
        text: Binding<String>,
        documentId: String,
        isFocused: Binding<Bool>,
        imageFolder: NotesFolder?,
        onPasteImage: @escaping @MainActor (NSPasteboard) -> String?,
        onSelectionAction: ((AddTaskChoice, String, NSRange) -> Void)? = nil,
        takesMenuCommands: Bool = true
    ) {
        _text = text
        self.documentId = documentId
        _isFocused = isFocused
        self.imageFolder = imageFolder
        self.onPasteImage = onPasteImage
        self.onSelectionAction = onSelectionAction
        configuration = Self.makeConfiguration(imageFolder: imageFolder, takesMenuCommands: takesMenuCommands)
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
            },
            onBuildContextMenu: contextMenu
        )
    }

    private var contextMenu: ((NSMenu, NSRange) -> NSMenu)? {
        guard let onSelectionAction else { return nil }
        let binding = $text
        return { menu, range in
            let text = binding.wrappedValue as NSString
            guard range.length > 0, NSMaxRange(range) <= text.length else { return menu }
            let selected = text.substring(with: range)
            return SelectionMenu.adding(to: menu) { choice in onSelectionAction(choice, selected, range) }
        }
    }

    private static func makeConfiguration(imageFolder: NotesFolder?, takesMenuCommands: Bool) -> MarkdownEditorConfiguration {
        var configuration = MarkdownEditorConfiguration.default
        configuration.textInsets = TextInsets(
            horizontal: DesignSystem.editorHorizontalInset,
            vertical: DesignSystem.editorVerticalInset
        )
        let bus = takesMenuCommands ? MarkdownEditorBus(
            applyBoldRequest: FormatRequest.bold,
            applyHeadingRequest: FormatRequest.heading,
            findClearHighlights: FindRequest.clear,
            findQuery: FindRequest.query
        ) : MarkdownEditorBus()
        if let imageFolder {
            configuration.services = MarkdownEditorServices(images: NoteImageProvider(folder: imageFolder), bus: bus)
        } else {
            configuration.services = MarkdownEditorServices(bus: bus)
        }
        return configuration
    }
}
