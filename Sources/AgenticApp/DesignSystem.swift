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
    static let usagePopoverWidth: CGFloat = 300
    /// The color of a pace that will not last to the reset: a system color.
    static let usageWarning: Color = .orange

    /// The menu bar panel: its fixed width, its inset and the space between its sections.
    static let menuPanelWidth: CGFloat = 320
    static let menuPanelInset: CGFloat = 14
    static let menuPanelSpacing: CGFloat = 10
    /// The hover highlight of a menu bar panel row.
    static let menuRowCornerRadius: CGFloat = 6
    static let menuRowHorizontalInset: CGFloat = 8
    static let menuRowVerticalInset: CGFloat = 4

    /// The Settings window's width, and the text field and spacing of each terminal size row.
    static let settingsWidth: CGFloat = 420
    static let settingsFieldWidth: CGFloat = 64
    static let settingsFieldSpacing: CGFloat = 8
}
