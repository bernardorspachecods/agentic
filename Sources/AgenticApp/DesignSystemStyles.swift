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

    func sheetPrimaryButton(isEnabled: Bool) -> some View {
        keyboardShortcut(isEnabled ? .defaultAction : nil)
            .disabled(!isEnabled)
    }

    func barBackground() -> some View {
        background(.bar)
    }
}
