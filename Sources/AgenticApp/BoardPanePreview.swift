import AgenticCore
import SwiftUI

/// The terminal preview of a Working card: the pane's last lines in a monospaced font on a subtle block, one text
/// line per pane line, never wrapped. The font size fits the pane's columns to the card's width, and the block has a
/// fixed height for the maximum number of lines at that size, so the cards of a row line up and a refresh does not
/// move the board. Before a capture the block is empty; after a failure it says `Preview unavailable`.
struct BoardPanePreview: View {
    let capture: PaneCapture?
    /// The card's width, measured from the block itself, which takes the width of the card's content.
    @State private var width: CGFloat = 0

    /// The block is measured as an empty, fixed-size view that the text cannot widen; the lines sit in an overlay on it
    /// and are clipped, so a line wider than the block never changes the width the font size is computed from.
    var body: some View {
        Spacer()
            .frame(maxWidth: .infinity, minHeight: blockHeight, maxHeight: blockHeight)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .overlay(alignment: .topLeading) {
                content.padding(DesignSystem.boardPreviewPadding)
            }
            .clipped()
            .boardPreviewBlock()
            .textSelection(.enabled)
    }

    @ViewBuilder
    private var content: some View {
        switch capture {
        case .preview(let preview)?:
            VStack(alignment: .leading, spacing: DesignSystem.Space.none) {
                ForEach(Array(preview.lines.enumerated()), id: \.offset) { _, line in
                    Text(verbatim: line.isEmpty ? " " : line)
                        .terminalPreviewText(size: glyphSize)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .frame(height: lineHeight, alignment: .leading)
                }
            }
        case .unavailable(let text)?:
            Text(text)
                .textRole(.cardBody)
        case nil:
            EmptyView()
        }
    }

    /// The font size of the lines: the pane's columns across the block's text width, clamped to the minimum and maximum.
    private var glyphSize: CGFloat {
        var columns: Int?
        if case .preview(let preview)? = capture { columns = preview.width }
        return Self.pointSize(width: width, columns: columns)
    }

    private var lineHeight: CGFloat {
        glyphSize * DesignSystem.boardPreviewLineHeightRatio
    }

    /// The block's height: the maximum number of lines at the font size, and the block's inset on both sides.
    private var blockHeight: CGFloat {
        CGFloat(DesignSystem.boardPreviewLines) * lineHeight + 2 * DesignSystem.boardPreviewPadding
    }

    /// The size at which `columns` glyphs of the pane fill `width` less the block's inset, clamped to the range.
    /// The smallest size when the width or the columns are not known yet.
    static func pointSize(width: CGFloat, columns: Int?) -> CGFloat {
        let smallest = DesignSystem.boardPreviewMinFontSize
        guard let columns, columns > 0, width > 0 else { return smallest }
        let textWidth = width - 2 * DesignSystem.boardPreviewPadding
        let fit = textWidth / (CGFloat(columns) * DesignSystem.boardPreviewGlyphRatio)
        return min(max(fit, smallest), DesignSystem.boardPreviewMaxFontSize)
    }
}
