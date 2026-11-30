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
    /// Called from the right-click menu of a selection, with "Add to Board…" or "Start Task…", the selected text and its
    /// range. Nil leaves the menu as it is.
    let onSelectionAction: ((AddTaskChoice, String, NSRange) -> Void)?
    private let configuration: MarkdownEditorConfiguration

    init(
        text: Binding<String>,
        documentId: String,
        isFocused: Binding<Bool>,
        imageFolder: NotesFolder?,
        onPasteImage: @escaping @MainActor (NSPasteboard) -> String?,
        onSelectionAction: ((AddTaskChoice, String, NSRange) -> Void)? = nil
    ) {
        _text = text
        self.documentId = documentId
        _isFocused = isFocused
        self.imageFolder = imageFolder
        self.onPasteImage = onPasteImage
        self.onSelectionAction = onSelectionAction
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
            },
            onBuildContextMenu: contextMenu
        )
    }

    /// The right-click menu builder: with a selection and a callback, it adds the two board items above the
    /// editor's own items. The selected text is read when the menu is built.
    private var contextMenu: ((NSMenu, NSRange) -> NSMenu)? {
        guard let onSelectionAction else { return nil }
        let binding = $text
        return { menu, range in
            let text = binding.wrappedValue as NSString
            // The range is the text view's; a binding that lags behind it must not be read past its end.
            guard range.length > 0, NSMaxRange(range) <= text.length else { return menu }
            let selected = text.substring(with: range)
            return SelectionMenu.adding(to: menu) { choice in onSelectionAction(choice, selected, range) }
        }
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
