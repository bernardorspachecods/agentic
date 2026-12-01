import AppKit
import SwiftUI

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
                        .padding(.leading, DesignSystem.textEditorTextInset)
                        .allowsHitTesting(false)
                }
            }
    }
}
