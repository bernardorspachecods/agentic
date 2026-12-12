import SwiftUI

extension View {
    func attentionColor(_ needsAttention: Bool) -> some View {
        foregroundStyle(needsAttention ? DesignSystem.usageWarning : Color.primary)
    }

    func usageGaugeTint(isLate: Bool) -> some View {
        tint(isLate ? DesignSystem.usageWarning : Color.accentColor)
    }

    func menuRowBackground(isHighlighted: Bool) -> some View {
        background(
            RoundedRectangle(cornerRadius: DesignSystem.menuRowCornerRadius, style: .continuous)
                .fill(isHighlighted ? Color.accentColor.opacity(DesignSystem.menuHighlightOpacity) : Color.clear)
        )
    }

    func boardCardBackground() -> some View {
        background(
            RoundedRectangle(cornerRadius: DesignSystem.boardCardCornerRadius, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
    }

    func sheetPrimaryButton(isEnabled: Bool) -> some View {
        keyboardShortcut(isEnabled ? .defaultAction : nil)
            .disabled(!isEnabled)
    }

    func sheetFieldBox() -> some View {
        background(
            RoundedRectangle(cornerRadius: DesignSystem.boardSheetFieldCornerRadius, style: .continuous)
                .strokeBorder(.separator)
        )
    }

    func boardCardSelection(_ isSelected: Bool) -> some View {
        overlay(
            RoundedRectangle(cornerRadius: DesignSystem.boardCardCornerRadius, style: .continuous)
                .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: DesignSystem.boardCardSelectionWidth)
        )
    }

    func devBadgeBackground() -> some View {
        background(Capsule().fill(DesignSystem.devChannelColor))
    }

    func barBackground() -> some View {
        background(.bar)
    }
}
