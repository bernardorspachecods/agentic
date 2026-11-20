import SwiftUI

/// Style modifiers for what the text roles do not cover: a color alone, a tint, a background. Each
/// names one meaning, so a view states the meaning and never the color, opacity or shape.
extension View {
    /// The primary color, or the warning color when `needsAttention`: a value or symbol that will
    /// not last until its reset. Sets no font, so it suits a symbol or a value inside a sized line.
    func attentionColor(_ needsAttention: Bool) -> some View {
        foregroundStyle(needsAttention ? DesignSystem.usageWarning : Color.primary)
    }

    /// The tint of a usage gauge: the accent color, or the warning color when `isLate`.
    func usageGaugeTint(isLate: Bool) -> some View {
        tint(isLate ? DesignSystem.usageWarning : Color.accentColor)
    }

    /// The highlight behind a menu bar panel row: the accent color at a menu-like opacity while
    /// `isHighlighted`, nothing otherwise. Its corners are `menuRowCornerRadius`.
    func menuRowBackground(isHighlighted: Bool) -> some View {
        background(
            RoundedRectangle(cornerRadius: DesignSystem.menuRowCornerRadius, style: .continuous)
                .fill(isHighlighted ? Color.accentColor.opacity(DesignSystem.menuHighlightOpacity) : Color.clear)
        )
    }

    /// The background of a board card: the system's control background, with the card's corners.
    func boardCardBackground() -> some View {
        background(
            RoundedRectangle(cornerRadius: DesignSystem.boardCardCornerRadius, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
    }

    /// The orange capsule behind the DEV label of a development build.
    func devBadgeBackground() -> some View {
        background(Capsule().fill(DesignSystem.devChannelColor))
    }

    /// The system bar material behind a strip that sits over content, such as the conflict banner.
    func barBackground() -> some View {
        background(.bar)
    }
}
