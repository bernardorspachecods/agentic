import CoreGraphics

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
}
