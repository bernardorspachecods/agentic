import SwiftUI

/// The layout of a board sheet, shared by Add To-do and Start Task: the heading, one grouped Form, and the
/// problem line and buttons. The Form spans the sheet's width, so its section boxes sit at the Form's own inset;
/// the heading and the footer are indented by the same inset, so every left and right edge lines up. The Form's
/// own top and bottom insets are the gaps, so the stack adds no spacing between its parts. No control shows a
/// focus ring, and the Form takes its full height with no inner scrolling.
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
            .focusEffectDisabled()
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

/// The free-text section that ends a board sheet: the label as the section header and a multi-line editor as its
/// row. The editor's height is the caller's, since the Add To-do sheet's description is shorter when Start is chosen.
struct BoardSheetEditorSection: View {
    let label: String
    @Binding var text: String
    let height: CGFloat

    var body: some View {
        Section(label) {
            TextEditor(text: $text)
                .textRole(.body)
                .scrollContentBackground(.hidden)
                .frame(height: height)
        }
    }
}
