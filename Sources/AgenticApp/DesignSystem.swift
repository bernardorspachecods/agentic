import CoreGraphics
import SwiftUI

/// Shared layout constants, defined once.
enum DesignSystem {
    static let windowMinWidth: CGFloat = 700
    static let windowMinHeight: CGFloat = 480
    static let sidebarMinWidth: CGFloat = 220
    static let sidebarIdealWidth: CGFloat = 260
    static let sidebarMaxWidth: CGFloat = 340
    static let editorFontSize: CGFloat = 16
    /// Margins between the editor text and the edges of its pane.
    static let editorHorizontalInset: CGFloat = 28
    static let editorVerticalInset: CGFloat = 16
    /// Space around the mode switch at the top of the sidebar.
    static let modeSwitchInset: CGFloat = 8
    /// Margin and spacing of the repo detail page.
    static let repoPageInset: CGFloat = 24
    static let repoPageSpacing: CGFloat = 16
    static let repoPageMaxWidth: CGFloat = 640

    /// The usage rows: spacing between rows and between lines, and the popover width.
    static let usageRowSpacing: CGFloat = 10
    static let usageLineSpacing: CGFloat = 4
    /// The width of the chevron that marks an expandable usage row, so the labels stay aligned.
    static let usageChevronWidth: CGFloat = 8
    static let usagePopoverWidth: CGFloat = 300
    /// The color of a pace that will not last to the reset: a system color.
    static let usageWarning: Color = .orange

    /// The menu bar item's glyph is a square of this size, in points.
    static let menuBarIconSize: CGFloat = 18

    /// The menu bar panel: its fixed width, its inset and the space between its sections.
    static let menuPanelWidth: CGFloat = 320
    /// The metrics of a native menu, measured from one: the text sits 17 pt from the menu's edge, a
    /// row's highlight is 5 pt from the edge and extends 12 pt around the text.
    static let menuPanelHorizontalInset: CGFloat = 17
    static let menuPanelTopInset: CGFloat = 14
    /// Below the last row: its highlight is 5 pt from the panel's edge, as in a native menu.
    static let menuPanelBottomInset: CGFloat = 5
    /// The hover highlight of a menu bar panel row: concentric with the panel's corners (about 15 pt)
    /// less the 5 pt between them, and continuous like every Apple corner.
    static let menuRowCornerRadius: CGFloat = 10
    static let menuRowHorizontalInset: CGFloat = 12
    /// The accent color's opacity behind a highlighted row: close to a native menu's selection.
    static let menuHighlightOpacity: Double = 0.75
    static let menuRowVerticalInset: CGFloat = 4
    /// Rows touch each other, as in a native menu: a 13 pt line plus the vertical inset is about 24 pt.
    static let menuRowSpacing: CGFloat = 0
    /// The space above and below a separator line, as in a native menu.
    static let menuSeparatorInset: CGFloat = 6

    /// The Settings window's width, and the text field and spacing of each terminal size row.
    static let settingsWidth: CGFloat = 420
    static let settingsFieldWidth: CGFloat = 64
    static let settingsFieldSpacing: CGFloat = 8
}
