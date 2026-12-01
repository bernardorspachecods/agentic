import AgenticCore
import SwiftUI

struct BoardDropFramesKey: PreferenceKey {
    static let defaultValue: [BoardDropTarget: CGRect] = [:]

    static func reduce(value: inout [BoardDropTarget: CGRect], nextValue: () -> [BoardDropTarget: CGRect]) {
        value.merge(nextValue()) { _, new in new }
    }
}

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

    func reportsDropFrame(_ target: BoardDropTarget) -> some View {
        background(
            GeometryReader { proxy in
                Color.clear.preference(
                    key: BoardDropFramesKey.self,
                    value: [target: proxy.frame(in: .named(DesignSystem.boardCoordinateSpace))]
                )
            }
        )
    }

    func boardCardDragged(_ isDragged: Bool) -> some View {
        opacity(isDragged ? DesignSystem.boardDraggedOpacity : 1)
    }

    func boardResizeArea(isActive: Bool) -> some View {
        foregroundStyle(.clear)
            .frame(width: DesignSystem.boardColumnSpacing)
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .overlay {
                if isActive {
                    Rectangle()
                        .fill(DesignSystem.boardResizeLineColor)
                        .frame(width: DesignSystem.boardResizeLineWidth)
                }
            }
    }

    func boardGhost() -> some View {
        opacity(DesignSystem.boardGhostOpacity)
            .scaleEffect(DesignSystem.boardGhostScale)
            .allowsHitTesting(false)
    }

    func boardPreviewBlock() -> some View {
        background(
            RoundedRectangle(cornerRadius: DesignSystem.boardPreviewCornerRadius, style: .continuous)
                .fill(DesignSystem.boardPreviewBackground)
        )
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.boardPreviewCornerRadius, style: .continuous))
    }

    func boardColumnTarget(_ isTarget: Bool) -> some View {
        background(
            RoundedRectangle(cornerRadius: DesignSystem.boardTargetCornerRadius, style: .continuous)
                .fill(isTarget ? Color.accentColor.opacity(DesignSystem.boardTargetOpacity) : Color.clear)
        )
    }

    func boardTrashZone(isTargeted: Bool) -> some View {
        background(
            RoundedRectangle(cornerRadius: DesignSystem.boardCardCornerRadius, style: .continuous)
                .fill(DesignSystem.trashZoneColor.opacity(isTargeted ? DesignSystem.trashZoneTargetOpacity : DesignSystem.trashZoneIdleOpacity))
        )
        .overlay(
            RoundedRectangle(cornerRadius: DesignSystem.boardCardCornerRadius, style: .continuous)
                .strokeBorder(
                    DesignSystem.trashZoneColor,
                    style: StrokeStyle(lineWidth: DesignSystem.trashZoneBorderWidth, dash: [DesignSystem.trashZoneDash])
                )
        )
    }

    func devBadgeBackground() -> some View {
        background(Capsule().fill(DesignSystem.devChannelColor))
    }

    func barBackground() -> some View {
        background(.bar)
    }

    func voiceNoteSurface() -> some View {
        glassEffect(.regular, in: RoundedRectangle(cornerRadius: DesignSystem.voiceNoteCornerRadius, style: .continuous))
    }

    func voiceNoteSymbolColor(isActive: Bool) -> some View {
        foregroundStyle(isActive ? Color.accentColor : Color.secondary)
    }

    func tagBackground() -> some View {
        background(Capsule().fill(DesignSystem.tagFill))
    }
}
