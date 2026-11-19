import SwiftUI

/// A row button for the menu bar panel that highlights while the pointer is over it, like an item
/// of a native menu: the accent color at a menu-like opacity behind white text. The label stays
/// aligned with the panel's other content; the highlight extends past it by `menuRowHorizontalInset`.
struct MenuRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        MenuRow(configuration: configuration)
    }

    /// A view of its own because hover state needs `@State`, which a style cannot hold.
    private struct MenuRow: View {
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled
        @State private var isHovering = false

        private var isHighlighted: Bool {
            isEnabled && (isHovering || configuration.isPressed)
        }

        var body: some View {
            configuration.label
                .font(.body)
                .foregroundStyle(isHighlighted ? Color.white : (isEnabled ? Color.primary : Color.secondary))
                .padding(.horizontal, DesignSystem.menuRowHorizontalInset)
                .padding(.vertical, DesignSystem.menuRowVerticalInset)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: DesignSystem.menuRowCornerRadius, style: .continuous)
                        .fill(isHighlighted ? Color.accentColor.opacity(DesignSystem.menuHighlightOpacity) : Color.clear)
                )
                .contentShape(Rectangle())
                .onHover { isHovering = $0 }
                .padding(.horizontal, -DesignSystem.menuRowHorizontalInset)
        }
    }
}
