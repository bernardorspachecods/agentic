import AgenticCore
import SwiftUI

/// The frames of the board's drop targets, in the board's coordinate space, collected from the views that
/// report them. Each target's frame is merged in; the board reads the result to find the target under the pointer.
struct BoardDropFramesKey: PreferenceKey {
    static let defaultValue: [BoardDropTarget: CGRect] = [:]

    static func reduce(value: inout [BoardDropTarget: CGRect], nextValue: () -> [BoardDropTarget: CGRect]) {
        value.merge(nextValue()) { _, new in new }
    }
}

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

    /// The sheet's primary button: the default action while `isEnabled`, disabled otherwise. A default
    /// button keeps its blue fill while disabled, so it stops being the default, and looks like any
    /// other disabled button, when it cannot run.
    func sheetPrimaryButton(isEnabled: Bool) -> some View {
        keyboardShortcut(isEnabled ? .defaultAction : nil)
            .disabled(!isEnabled)
    }

    /// The outlined box of a multi-line field in a sheet, like the title field's: a separator outline.
    func sheetFieldBox() -> some View {
        background(
            RoundedRectangle(cornerRadius: DesignSystem.boardSheetFieldCornerRadius, style: .continuous)
                .strokeBorder(.separator)
        )
    }

    /// The outline of a board card: the accent color while `isSelected`, nothing otherwise. The card's corners.
    func boardCardSelection(_ isSelected: Bool) -> some View {
        overlay(
            RoundedRectangle(cornerRadius: DesignSystem.boardCardCornerRadius, style: .continuous)
                .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: DesignSystem.boardCardSelectionWidth)
        )
    }

    /// Reports the frame of the view as the drop target `target`, in the board's coordinate space.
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

    /// The card left in its column while it is dragged: faded.
    func boardCardDragged(_ isDragged: Bool) -> some View {
        opacity(isDragged ? DesignSystem.boardDraggedOpacity : 1)
    }

    /// The drag area between two board columns: the column spacing wide, the full height, and it takes the
    /// pointer. It draws nothing at rest; while `isActive` it draws a thin line down its center. The fill is
    /// clear rather than an opacity of 0, because SwiftUI does not hit-test a view that is fully transparent.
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

    /// The copy of a card that follows the pointer while it is dragged: slightly larger and see-through, and
    /// it takes no clicks.
    func boardGhost() -> some View {
        opacity(DesignSystem.boardGhostOpacity)
            .scaleEffect(DesignSystem.boardGhostScale)
            .allowsHitTesting(false)
    }

    /// The block of a card's terminal preview: a subtle background with rounded corners, and the text clipped to it.
    func boardPreviewBlock() -> some View {
        background(
            RoundedRectangle(cornerRadius: DesignSystem.boardPreviewCornerRadius, style: .continuous)
                .fill(DesignSystem.boardPreviewBackground)
        )
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.boardPreviewCornerRadius, style: .continuous))
    }

    /// The highlight of a board column that a dragged card would drop on: the accent color while `isTarget`.
    func boardColumnTarget(_ isTarget: Bool) -> some View {
        background(
            RoundedRectangle(cornerRadius: DesignSystem.boardTargetCornerRadius, style: .continuous)
                .fill(isTarget ? Color.accentColor.opacity(DesignSystem.boardTargetOpacity) : Color.clear)
        )
    }

    /// The trash zone under the board's columns: a dashed, tinted box. Its fill is stronger while a card
    /// that Delete accepts hovers over it.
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

    /// The orange capsule behind the DEV label of a development build.
    func devBadgeBackground() -> some View {
        background(Capsule().fill(DesignSystem.devChannelColor))
    }

    /// The system bar material behind a strip that sits over content, such as the conflict banner.
    func barBackground() -> some View {
        background(.bar)
    }

    /// The surface of the voice note panel: Liquid Glass in a rounded rectangle, with the panel's corners.
    func voiceNoteSurface() -> some View {
        glassEffect(.regular, in: RoundedRectangle(cornerRadius: DesignSystem.voiceNoteCornerRadius, style: .continuous))
    }

    /// The accent color of a symbol that is active (dictating, saved), the secondary color otherwise.
    func voiceNoteSymbolColor(isActive: Bool) -> some View {
        foregroundStyle(isActive ? Color.accentColor : Color.secondary)
    }

    /// The capsule behind a key cap or a tag: a faint shade of the primary color.
    func tagBackground() -> some View {
        background(Capsule().fill(DesignSystem.tagFill))
    }
}
