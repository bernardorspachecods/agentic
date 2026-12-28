import AppKit
import AgenticCore
import CoreGraphics
import SwiftUI

enum DesignSystem {
    enum Space {
        static let none: CGFloat = 0
        static let hairline: CGFloat = 2
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
    }

    static let editorFontSize: CGFloat = 16
    static let editorHorizontalInset: CGFloat = 28
    static let editorVerticalInset: CGFloat = 16
    static let caretRevealMargin: CGFloat = 24

    static let usageRowSpacing: CGFloat = 10
    static let usageLineSpacing: CGFloat = Space.xs
    static let usageChevronWidth: CGFloat = 8
    static let usagePopoverWidth: CGFloat = 300
    static let usageWarning: Color = .orange

    static let menuBarIconSize: CGFloat = 18
    static let menuBarHoldColor: NSColor = .controlAccentColor
    static let menuBarLidColor: NSColor = .systemRed
    static let menuBarOuterLightHex = "#000000"
    static let menuBarOuterDarkHex = "#FFFFFF"

    static let menuPanelWidth: CGFloat = 320
    static let menuPanelHorizontalInset: CGFloat = 17
    static let menuPanelTopInset: CGFloat = 14
    static let menuPanelBottomInset: CGFloat = 5
    static let menuRowCornerRadius: CGFloat = 10
    static let menuRowHorizontalInset: CGFloat = Space.md
    static let menuHighlightOpacity: Double = 0.75
    static let menuRowVerticalInset: CGFloat = Space.xs
    static let menuRowSpacing: CGFloat = Space.none
    static let menuSeparatorInset: CGFloat = 6

    static let settingsWidth: CGFloat = 580
    static let settingsFieldWidth: CGFloat = 64
    static let settingsFieldSpacing: CGFloat = Space.sm
    static let groupedFormInset: CGFloat = 20
    static let startSheetWidth: CGFloat = 460
    static let newTaskFormEditorHeight: CGFloat = 160
    static let promptImageThumbnailHeight: CGFloat = 56
    static let promptImageSpacing: CGFloat = Space.sm
    static let promptImageCornerRadius: CGFloat = 6
    static let promptImagePopoverWidth: CGFloat = 480
    static let newTaskFormStartEditorHeight: CGFloat = 80
    static let textEditorTextInset: CGFloat = 5
    static let newTaskPanelCornerRadius: CGFloat = 12
    static let newTaskPanelHandleHeight: CGFloat = 48
    static let newTaskPanelBackground: Color = Color(nsColor: .windowBackgroundColor)

    static let repoChevronWidth: CGFloat = Space.md
    static let repoSymbolWidth: CGFloat = Space.lg
    static let repoRowSpacing: CGFloat = Space.sm
    static let sidebarChildIndent: CGFloat = repoChevronWidth + repoRowSpacing + repoSymbolWidth + repoRowSpacing

    static let settingsRepoListHeight: CGFloat = 450

    static let settingsShortcutListHeight: CGFloat = 460

    static let sidePanelWidth: CGFloat = 600
    static let sidePanelTabWidth: CGFloat = 8
    static let sidePanelTabHeight: CGFloat = 96
    static let sidePanelTabCornerRadius: CGFloat = Space.xs
    static let sidePanelTabColor: NSColor = .systemGray
    static let sidePanelBackground: Color = Color(nsColor: .windowBackgroundColor)
    static let sidePanelHeaderPadding: CGFloat = Space.sm
    static let sidePanelLogoSize: CGFloat = 20
    static let sidePanelLogoColor: Color = .primary
    static let sidePanelSidebarWidth: CGFloat = 170
    static func sidePanelWidth(sidebarHidden: Bool) -> CGFloat {
        sidebarHidden ? sidePanelWidth - sidePanelSidebarWidth : sidePanelWidth
    }
    static let sidePanelSidebarTopInset: CGFloat = Space.lg
    static let gridDropZoneCornerRadius: CGFloat = Space.sm
    static let gridDropZoneBorderWidth: CGFloat = Space.hairline
    static let gridDropZoneBorder: Color = .accentColor
    static let gridDropZoneDuration: TimeInterval = 0.15
}
