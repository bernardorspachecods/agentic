import AppKit
import AgenticCore
import CoreGraphics
import SwiftUI

/// Shared layout constants, defined once. Views never name a font, a color, an opacity or a number
/// for spacing, size or radius themselves: they use the text roles (`DesignSystemText.swift`), the
/// style modifiers (`DesignSystemStyles.swift`) and these constants. `scripts/check-style.sh` enforces it.
enum DesignSystem {
    /// The spacing scale, in points. Every padding and stack spacing of a view is one of these or a
    /// semantic constant below that is defined from one.
    enum Space {
        static let none: CGFloat = 0
        static let hairline: CGFloat = 2
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
    }

    /// The menu bar glyph at the leading side of the window's toolbar, in place of the title text: a square
    /// about the height of the toolbar's title, so it sits level with the sidebar toggle.
    static let toolbarIconSize: CGFloat = 20

    /// The leading inset of the toolbar glyph, measured on screen: with the sidebar visible its left edge sat
    /// about 11 pt left of the board's first column content (Space.lg from the detail edge). Adding this
    /// puts the glyph's left edge on the same line as the columns.
    static let toolbarIconLeading: CGFloat = 11

    static let windowMinWidth: CGFloat = 700
    static let windowMinHeight: CGFloat = 480
    static let sidebarMinWidth: CGFloat = 220
    static let sidebarIdealWidth: CGFloat = 260
    static let sidebarMaxWidth: CGFloat = 340
    static let editorFontSize: CGFloat = 16
    /// Margins between the editor text and the edges of its pane.
    static let editorHorizontalInset: CGFloat = 28
    static let editorVerticalInset: CGFloat = 16

    /// The usage rows: spacing between rows and between lines, and the popover width.
    static let usageRowSpacing: CGFloat = 10
    static let usageLineSpacing: CGFloat = Space.xs
    /// The width of the chevron that marks an expandable usage row, so the labels stay aligned.
    static let usageChevronWidth: CGFloat = 8
    static let usagePopoverWidth: CGFloat = 300
    /// The color of a pace that will not last to the reset: a system color.
    static let usageWarning: Color = .orange

    /// The orange of a development build: the DEV pill in the toolbar and the dev app icon (`AppIcon-dev.svg`).
    static let devChannelColor: Color = Color(red: 1, green: 149.0 / 255.0, blue: 0)

    /// The menu bar item's glyph is a square of this size, in points.
    static let menuBarIconSize: CGFloat = 18
    /// While Keep Awake holds the Mac, the glyph's middle stroke is the system accent color (the color of the
    /// usage gauges), resolved when the glyph is drawn, so it follows the owner's accent setting and the
    /// appearance. Its outer strokes are black on a light menu bar and white on a dark one; hex text,
    /// because the glyph is an SVG.
    static let menuBarHoldColor: NSColor = .controlAccentColor
    static let menuBarOuterLightHex = "#000000"
    static let menuBarOuterDarkHex = "#FFFFFF"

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
    static let menuRowHorizontalInset: CGFloat = Space.md
    /// The accent color's opacity behind a highlighted row: close to a native menu's selection.
    static let menuHighlightOpacity: Double = 0.75
    static let menuRowVerticalInset: CGFloat = Space.xs
    /// Rows touch each other, as in a native menu: a 13 pt line plus the vertical inset is about 24 pt.
    static let menuRowSpacing: CGFloat = Space.none
    /// The space above and below a separator line, as in a native menu.
    static let menuSeparatorInset: CGFloat = 6

    /// The Settings window's width, and the text field and spacing of each terminal size row.
    static let settingsWidth: CGFloat = 420
    static let settingsFieldWidth: CGFloat = 64
    static let settingsFieldSpacing: CGFloat = Space.sm
    /// The board section: the smallest width of Working, which takes the rest of the row, and the
    /// space between columns. Below the row's minimum (the two side columns, Working and two spaces) the row
    /// scrolls horizontally instead of squeezing.
    static let boardWorkingMinWidth: CGFloat = 280
    static let boardColumnSpacing: CGFloat = Space.md
    /// The line that shows a boundary is under the pointer or dragged: its width and color.
    static let boardResizeLineWidth: CGFloat = 2
    static let boardResizeLineColor: Color = Color(nsColor: .separatorColor)
    /// The smallest width of the row for the given side column widths: both sides, Working's minimum and two
    /// spaces. The side widths are the owner's, see `BoardColumnWidths`, which holds their default.
    static func boardColumnsMinWidth(toDo: CGFloat, toMerge: CGFloat) -> CGFloat {
        toDo + boardWorkingMinWidth + toMerge + boardColumnSpacing * 2
    }
    /// The smallest width of a card in Working's grid: a wide window shows as many cards per row as fit, and
    /// the space between the cards of a row and between the rows.
    static let boardCardMinWidth: CGFloat = 420
    static let boardCardGridSpacing: CGFloat = Space.sm
    /// The padding and corner radius of a card, the lines of a card's body shown, and the sheet's size.
    static let boardCardPadding: CGFloat = Space.sm
    static let boardCardCornerRadius: CGFloat = 8
    static let boardCardBodyLines: Int = 3
    /// The terminal preview on a Working card: the block's inset, corner radius, the opacity of its
    /// background (the primary color, so it is a subtle shade in both appearances), and the font size range.
    /// The font size fits the pane's columns to the card's width, using the width of one glyph as a share of the
    /// font size; the line height is a share of the font size too. The block holds `boardPreviewLines` lines.
    static let boardPreviewPadding: CGFloat = Space.xs
    static let boardPreviewCornerRadius: CGFloat = 6
    static let boardPreviewOpacity: Double = 0.06
    static let boardPreviewBackground: Color = Color.primary.opacity(boardPreviewOpacity)
    static let boardPreviewGlyphRatio: CGFloat = 0.6
    static let boardPreviewLineHeightRatio: CGFloat = 1.2
    static let boardPreviewMinFontSize: CGFloat = 6
    static let boardPreviewMaxFontSize: CGFloat = 11
    static let boardPreviewLines: Int = PanePreview.defaultMaxLines
    /// The outline of a selected card, the corners of a column while a card would drop on it, and the
    /// opacity of that highlight.
    static let boardCardSelectionWidth: CGFloat = 2
    static let boardTargetCornerRadius: CGFloat = 10
    static let boardTargetOpacity: Double = 0.12
    /// The trash zone under the columns while a card is dragged: its height, its color, the dashed border,
    /// and the fill at rest and while a card hovers over it.
    static let trashZoneHeight: CGFloat = 44
    static let trashZoneColor: Color = .red
    static let trashZoneBorderWidth: CGFloat = 1.5
    static let trashZoneDash: CGFloat = 6
    static let trashZoneIdleOpacity: Double = 0.08
    static let trashZoneTargetOpacity: Double = 0.3
    /// The board's coordinate space, which the drag and the drop frames are measured in. The movement a press
    /// needs before it is a drag, the width of the ghost copy that follows the pointer, its opacity and scale,
    /// and the opacity of the card left in its column while it is dragged.
    static let boardCoordinateSpace = "board"
    static let boardDragMinimumDistance: CGFloat = 6
    static let boardGhostWidth: CGFloat = 200
    static let boardGhostOpacity: Double = 0.85
    static let boardGhostScale: CGFloat = 1.04
    static let boardDraggedOpacity: Double = 0.4
    /// The width of the sheets: New To-do (with Note, To-do or Task) and Start Task.
    static let sheetWidth: CGFloat = 380
    /// The leading and trailing inset of a grouped Form's section boxes, measured in the running app. The sheet's
    /// heading and footer are indented by it, so their edges line up with the boxes.
    static let groupedFormInset: CGFloat = 20
    /// The Start Task sheet is wider, so each labeled row (label left, segmented control right) fits on one line.
    static let startSheetWidth: CGFloat = 460
    /// The card detail sheet: its width, and the height of its scrolling body.
    static let detailSheetWidth: CGFloat = 520
    static let detailBodyHeight: CGFloat = 280
    static let boardSheetEditorHeight: CGFloat = 160
    /// The thumbnails of the images a task's prompt will show, under the sheet's text: their height, the
    /// space between them, their corners, and the width of the larger image a thumbnail's popover shows.
    static let promptImageThumbnailHeight: CGFloat = 56
    static let promptImageSpacing: CGFloat = Space.sm
    static let promptImageCornerRadius: CGFloat = 6
    static let promptImagePopoverWidth: CGFloat = 480
    /// The description box of the New To-do sheet when Task is chosen: shorter, so the start options fit on a laptop screen.
    static let boardStartSheetEditorHeight: CGFloat = 80
    /// Where the first character of a `TextEditor` line starts: its text container's line fragment padding. An
    /// overlaid prompt is indented by it, so it sits where the typed text will.
    static let textEditorTextInset: CGFloat = 5
    /// The corners of the New To-do sheet's description box, close to the title field's.
    static let boardSheetFieldCornerRadius: CGFloat = 6
    /// The New To-do panel has no system frame, so its own background has these corners and the window's
    /// background color, the same one a sheet uses in both appearances.
    static let newTaskPanelCornerRadius: CGFloat = 12
    static let newTaskPanelBackground: Color = Color(nsColor: .windowBackgroundColor)
    /// The background behind a search match in a board card. The system's find highlight, which is light
    /// on light and dark on dark, so the match reads in both appearances.
    static let searchHighlight: Color = Color(nsColor: .findHighlightColor)
    /// The text color of a search match: dark on the yellow highlight, in both appearances, as Apple's find does.
    static let searchHighlightText: Color = .black

    /// The parts of a repo row, left to right: the chevron's width, the folder symbol's fixed width and
    /// the spacing between the parts of the row. The indent of the rows under a repo (its notes or
    /// columns) is their sum, so the child rows start where the repo's name starts, whatever these are.
    static let repoChevronWidth: CGFloat = Space.md
    static let repoSymbolWidth: CGFloat = Space.lg
    static let repoRowSpacing: CGFloat = Space.sm
    static let sidebarChildIndent: CGFloat = repoChevronWidth + repoRowSpacing + repoSymbolWidth + repoRowSpacing

    /// The voice note panel: its fixed width while it edits, its glass surface's corners, and the width of the
    /// leading mark of a field. Its height follows its content; after a save it is as wide as its line.
    static let voiceNotePanelWidth: CGFloat = 340
    static let voiceNoteCornerRadius: CGFloat = Space.xl
    static let voiceNoteSymbolWidth: CGFloat = Space.lg
    /// The label column of the preview's label-value rows: wide enough for "Repository" in the caption font.
    static let voiceNoteLabelWidth: CGFloat = 76
    /// The symbols of the panel: the leading mark of the compose field, the mark while dictating, the saved
    /// confirmation and a problem.
    static let voiceNoteTypeSymbol = "square.and.pencil"
    static let voiceNoteDictationSymbol = "waveform"
    static let voiceNoteSavedSymbol = "checkmark.circle.fill"
    static let voiceNoteProblemSymbol = "exclamationmark.triangle.fill"
    /// The capsule behind a key cap of the hint row and the "New" tag: its inset and the fill's opacity, a
    /// shade of the primary color so it reads in both appearances.
    static let tagHorizontalInset: CGFloat = Space.sm
    static let tagVerticalInset: CGFloat = Space.hairline
    static let tagOpacity: Double = 0.1
    static let tagFill: Color = Color.primary.opacity(tagOpacity)

    /// The height of the Repositories tab in the Settings window: the menu bar action section and about
    /// five rows, so the window does not collapse when the list is empty and does not grow with a long
    /// list, which scrolls.
    static let settingsRepoListHeight: CGFloat = 450

    /// The height of the Shortcuts tab: about twelve rows of the grouped form, so the window fits a small laptop
    /// screen at full height. The tab scrolls beyond it, and Restore Defaults and the caption stay reachable.
    static let settingsShortcutListHeight: CGFloat = 460
}
