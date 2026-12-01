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
        static let xl: CGFloat = 24
    }

    static let toolbarIconSize: CGFloat = 20

    static let toolbarIconLeading: CGFloat = 11

    static let windowMinWidth: CGFloat = 700
    static let windowMinHeight: CGFloat = 480
    static let sidebarMinWidth: CGFloat = 220
    static let sidebarIdealWidth: CGFloat = 260
    static let sidebarMaxWidth: CGFloat = 340
    static let editorFontSize: CGFloat = 16
    static let editorHorizontalInset: CGFloat = 28
    static let editorVerticalInset: CGFloat = 16

    static let usageRowSpacing: CGFloat = 10
    static let usageLineSpacing: CGFloat = Space.xs
    static let usageChevronWidth: CGFloat = 8
    static let usagePopoverWidth: CGFloat = 300
    static let usageWarning: Color = .orange

    static let devChannelColor: Color = Color(red: 1, green: 149.0 / 255.0, blue: 0)

    static let menuBarIconSize: CGFloat = 18
    static let menuBarHoldColor: NSColor = .controlAccentColor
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

    static let settingsWidth: CGFloat = 420
    static let settingsFieldWidth: CGFloat = 64
    static let settingsFieldSpacing: CGFloat = Space.sm
    static let boardWorkingMinWidth: CGFloat = 280
    static let boardColumnSpacing: CGFloat = Space.md
    static let boardResizeLineWidth: CGFloat = 2
    static let boardResizeLineColor: Color = Color(nsColor: .separatorColor)
    static func boardColumnsMinWidth(toDo: CGFloat, toMerge: CGFloat) -> CGFloat {
        toDo + boardWorkingMinWidth + toMerge + boardColumnSpacing * 2
    }
    static let boardCardMinWidth: CGFloat = 420
    static let boardCardGridSpacing: CGFloat = Space.sm
    static let boardCardPadding: CGFloat = Space.sm
    static let boardCardCornerRadius: CGFloat = 8
    static let boardCardBodyLines: Int = 3
    static let boardPreviewPadding: CGFloat = Space.xs
    static let boardPreviewCornerRadius: CGFloat = 6
    static let boardPreviewOpacity: Double = 0.06
    static let boardPreviewBackground: Color = Color.primary.opacity(boardPreviewOpacity)
    static let boardPreviewGlyphRatio: CGFloat = 0.6
    static let boardPreviewLineHeightRatio: CGFloat = 1.2
    static let boardPreviewMinFontSize: CGFloat = 6
    static let boardPreviewMaxFontSize: CGFloat = 11
    static let boardPreviewLines: Int = PanePreview.defaultMaxLines
    static let boardCardSelectionWidth: CGFloat = 2
    static let boardTargetCornerRadius: CGFloat = 10
    static let boardTargetOpacity: Double = 0.12
    static let trashZoneHeight: CGFloat = 44
    static let trashZoneColor: Color = .red
    static let trashZoneBorderWidth: CGFloat = 1.5
    static let trashZoneDash: CGFloat = 6
    static let trashZoneIdleOpacity: Double = 0.08
    static let trashZoneTargetOpacity: Double = 0.3
    static let boardCoordinateSpace = "board"
    static let boardDragMinimumDistance: CGFloat = 6
    static let boardGhostWidth: CGFloat = 200
    static let boardGhostOpacity: Double = 0.85
    static let boardGhostScale: CGFloat = 1.04
    static let boardDraggedOpacity: Double = 0.4
    static let sheetWidth: CGFloat = 380
    static let groupedFormInset: CGFloat = 20
    static let startSheetWidth: CGFloat = 460
    static let detailSheetWidth: CGFloat = 520
    static let detailBodyHeight: CGFloat = 280
    static let boardSheetEditorHeight: CGFloat = 160
    static let promptImageThumbnailHeight: CGFloat = 56
    static let promptImageSpacing: CGFloat = Space.sm
    static let promptImageCornerRadius: CGFloat = 6
    static let promptImagePopoverWidth: CGFloat = 480
    static let boardStartSheetEditorHeight: CGFloat = 80
    static let textEditorTextInset: CGFloat = 5
    static let boardSheetFieldCornerRadius: CGFloat = 6
    static let newTaskPanelCornerRadius: CGFloat = 12
    static let newTaskPanelBackground: Color = Color(nsColor: .windowBackgroundColor)
    static let searchHighlight: Color = Color(nsColor: .findHighlightColor)
    static let searchHighlightText: Color = .black

    static let repoChevronWidth: CGFloat = Space.md
    static let repoSymbolWidth: CGFloat = Space.lg
    static let repoRowSpacing: CGFloat = Space.sm
    static let sidebarChildIndent: CGFloat = repoChevronWidth + repoRowSpacing + repoSymbolWidth + repoRowSpacing

    static let voiceNotePanelWidth: CGFloat = 340
    static let voiceNoteCornerRadius: CGFloat = Space.xl
    static let voiceNoteSymbolWidth: CGFloat = Space.lg
    static let voiceNoteLabelWidth: CGFloat = 76
    static let voiceNoteTypeSymbol = "square.and.pencil"
    static let voiceNoteDictationSymbol = "waveform"
    static let voiceNoteSavedSymbol = "checkmark.circle.fill"
    static let voiceNoteProblemSymbol = "exclamationmark.triangle.fill"
    static let tagHorizontalInset: CGFloat = Space.sm
    static let tagVerticalInset: CGFloat = Space.hairline
    static let tagOpacity: Double = 0.1
    static let tagFill: Color = Color.primary.opacity(tagOpacity)

    static let settingsRepoListHeight: CGFloat = 450

    static let settingsShortcutListHeight: CGFloat = 460
}
