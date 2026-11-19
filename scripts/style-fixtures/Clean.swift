// Fixture for check-style.sh --self-test: legitimate code that must report nothing. A number, a
// color or a font that appears only in a comment or a string is not a style: .font(.caption) 12.
import SwiftUI

struct Clean: View {
    let isLate: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            Text("padding(12) and Color.red are only text")
                .textRole(.caption)
            Text("b")
                .textRole(isLate ? .caption : .captionSecondary)
            Text("c")
                .foregroundStyle(DesignSystem.usageWarning)
            Text("d")
                .monospacedDigit()
                .attentionColor(isLate)
                .padding(DesignSystem.menuPanelBottomInset)
                .padding(.horizontal, -DesignSystem.menuRowHorizontalInset)
                .padding(.vertical, DesignSystem.Space.xs)
            HStack(spacing: DesignSystem.settingsFieldSpacing) {
                Spacer()
                Image(systemName: "gauge")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(width: DesignSystem.menuPanelWidth)
            .background(MenuPanelWindowCapture(handle: handle))
            .background(DesignSystem.usageWarning)
            .menuRowBackground(isHighlighted: isLate)
            .barBackground()
            Button("e") {}
                .buttonStyle(.plain)
                .controlSize(.small)
                .lineLimit(1)
            Text("\(1 + 2) \(Color.red)")
        }
        .overlay { Text("f") }
    }
}
