import AppKit
import SwiftUI

/// The layout of a board sheet, shared by New To-do and Start Task: the heading, one grouped Form, and the
/// problem line and buttons. The Form spans the sheet's width, so its section boxes sit at the Form's own inset;
/// the heading and the footer are indented by the same inset, so every left and right edge lines up. The Form's
/// own top and bottom insets are the gaps, so the stack adds no spacing between its parts. The controls take keyboard
/// focus, with the system's focus ring, when Keyboard Navigation is on in macOS, and the Form takes its full height
/// with no inner scrolling.
struct BoardSheetLayout<Heading: View, Content: View, Footer: View>: View {
    let heading: Heading
    let content: Content
    let footer: Footer

    init(
        @ViewBuilder heading: () -> Heading,
        @ViewBuilder content: () -> Content,
        @ViewBuilder footer: () -> Footer
    ) {
        self.heading = heading()
        self.content = content()
        self.footer = footer()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.none) {
            heading
                .padding(.horizontal, DesignSystem.groupedFormInset)
            Form {
                content
            }
            .formStyle(.grouped)
            // The sheet sizes to the whole form: no inner scrolling, so every row is shown at full height.
            .scrollDisabled(true)
            .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
                footer
            }
            .padding(.horizontal, DesignSystem.groupedFormInset)
        }
        .padding(.vertical, DesignSystem.Space.lg)
        .frame(width: DesignSystem.startSheetWidth)
    }
}

/// The board's message inside an open sheet, with its OK: the one definition the New To-do, Start Task and card detail
/// sheets share, since the window's alert cannot present over a sheet. The OK is the sheet's default button.
struct BoardSheetMessage: View {
    let text: String
    let onOK: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
            Text(text)
                .textRole(.body)
            HStack {
                Spacer()
                Button(Strings.okButton, action: onOK)
                    .keyboardShortcut(.defaultAction)
            }
        }
    }
}

/// The free-text section that ends a board sheet: the label as the section header and a multi-line editor as its
/// row, with the thumbnails of the images in `imagePaths` under it (`PromptImageStrip`, nothing when there are none).
/// The editor's height is the caller's, since the New To-do sheet's description is shorter when Start is chosen.
/// `prompt` is drawn inside the empty editor, where a text field draws its prompt, so a required field says so the
/// same way in every sheet. `focusRequest` asks the editor for the keys (`PasteImageTextEditor`), for a caller that has no
/// sheet to focus its first field; each new value asks again. `onPasteImage` gets an image paste and returns its Markdown (`PasteImageTextEditor`).
struct BoardSheetEditorSection: View {
    let label: String
    @Binding var text: String
    var prompt: String?
    let height: CGFloat
    var focusRequest = 0
    var imagePaths: [String] = []
    var onPasteImage: (NSPasteboard) -> String?

    var body: some View {
        Section(label) {
            editor
            PromptImageStrip(paths: imagePaths)
        }
    }

    private var editor: some View {
        PasteImageTextEditor(text: $text, focusRequest: focusRequest, onPaste: onPasteImage)
            .frame(height: height)
            .overlay(alignment: .topLeading) {
                if let prompt, text.isEmpty {
                    Text(prompt)
                        .textRole(.placeholder)
                        // The editor's text starts after its line fragment padding; the prompt starts there too.
                        .padding(.leading, DesignSystem.textEditorTextInset)
                        .allowsHitTesting(false)
                }
            }
    }
}
