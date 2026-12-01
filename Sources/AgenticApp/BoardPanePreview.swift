import AgenticCore
import SwiftUI

struct BoardPanePreview: View {
    let capture: PaneCapture?
    @State private var width: CGFloat = 0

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

    private var glyphSize: CGFloat {
        var columns: Int?
        if case .preview(let preview)? = capture { columns = preview.width }
        return Self.pointSize(width: width, columns: columns)
    }

    private var lineHeight: CGFloat {
        glyphSize * DesignSystem.boardPreviewLineHeightRatio
    }

    private var blockHeight: CGFloat {
        CGFloat(DesignSystem.boardPreviewLines) * lineHeight + 2 * DesignSystem.boardPreviewPadding
    }

    static func pointSize(width: CGFloat, columns: Int?) -> CGFloat {
        let smallest = DesignSystem.boardPreviewMinFontSize
        guard let columns, columns > 0, width > 0 else { return smallest }
        let textWidth = width - 2 * DesignSystem.boardPreviewPadding
        let fit = textWidth / (CGFloat(columns) * DesignSystem.boardPreviewGlyphRatio)
        return min(max(fit, smallest), DesignSystem.boardPreviewMaxFontSize)
    }
}
