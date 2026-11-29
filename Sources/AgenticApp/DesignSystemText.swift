import AppKit
import SwiftUI

/// The text roles: each bundles a font and a color, and is the only way a view gives text a style.
/// A view writes `.textRole(.caption)`, never `.font(...)` or `.foregroundStyle(...)`; the menu bar
/// panel and the in-app windows use the same role for the same kind of text.
///
/// `scripts/check-style.sh` lists these cases (name and the doc line above it) in its error
/// messages, so keep one `///` line above each case that says what it replaces and where it is used.
enum TextRole {
    /// Body font, primary color. Ordinary text: empty-state lines, names in a list row.
    case body
    /// Body font, secondary color. A dimmed or de-emphasized line: "no repos", a name of a repo whose folder is gone.
    case bodySecondary
    /// Caption font, primary color. A small label or line: the gauge's label and percentage, a notice.
    case caption
    /// Caption font, secondary color. A small supporting line: resets, paths in a row, settings footnotes.
    case captionSecondary
    /// Caption font, semibold, secondary (gray) color. The title of a group of rows, in the menu bar panel and
    /// in a window alike: "Claude", "Codex", "Open Claude". The one role for it, so two titles
    /// cannot look different.
    case groupTitle
    /// Subheadline font, semibold, primary color. The title of a block inside a popover.
    case subtitle
    /// Title2 font, semibold, primary color. The most prominent line of a sheet: the title of the task being started.
    case sheetTitle
    /// Callout font, secondary color. A sentence that explains a state, such as a failure reason.
    case explanation
    /// Body font, primary color. The label of a menu bar panel row at rest.
    case menuRow
    /// Body font, secondary color. The label of a disabled menu bar panel row.
    case menuRowDisabled
    /// Body font, white. The label of a menu bar panel row under the pointer, on the highlight.
    case menuRowHighlighted
    /// Headline font, primary color. The title of a board card: the most prominent line of the card.
    case cardTitle
    /// Caption2 font, secondary color. A card's repo, kind, parent, child count, units, branch and note lines.
    case cardMeta
    /// Caption font, tertiary color. The first lines of a board card's body: the quietest line of the card.
    case cardBody
    /// Caption font, heavy, white. The DEV label on the orange pill of a development build.
    case devBadge
    /// Body font, the system placeholder color. The hint inside an empty field, such as "Required", drawn the way a
    /// text field draws its prompt.
    case placeholder
    /// Title3 font, primary color. The line of a voice note: the largest text of the voice note panel, in the
    /// compose field and the preview's line.
    case noteTitle

    var font: Font {
        switch self {
        case .body, .bodySecondary, .menuRow, .menuRowDisabled, .menuRowHighlighted, .placeholder:
            return .body
        case .noteTitle:
            return .title3
        case .caption, .captionSecondary, .cardBody:
            return .caption
        case .cardTitle:
            return .headline
        case .cardMeta:
            return .caption2
        case .groupTitle:
            return .caption.weight(.semibold)
        case .devBadge:
            return .caption.weight(.heavy)
        case .subtitle:
            return .subheadline.weight(.semibold)
        case .sheetTitle:
            return .title2.weight(.semibold)
        case .explanation:
            return .callout
        }
    }

    var style: AnyShapeStyle {
        switch self {
        case .body, .caption, .subtitle, .sheetTitle, .cardTitle, .noteTitle:
            return AnyShapeStyle(HierarchicalShapeStyle.primary)
        case .cardBody:
            return AnyShapeStyle(HierarchicalShapeStyle.tertiary)
        case .bodySecondary, .captionSecondary, .groupTitle, .explanation, .cardMeta:
            return AnyShapeStyle(HierarchicalShapeStyle.secondary)
        case .menuRow:
            return AnyShapeStyle(Color.primary)
        case .menuRowDisabled:
            return AnyShapeStyle(Color.secondary)
        case .menuRowHighlighted, .devBadge:
            return AnyShapeStyle(Color.white)
        case .placeholder:
            return AnyShapeStyle(Color(nsColor: .placeholderTextColor))
        }
    }
}

extension View {
    /// Gives the view's text the font and color of `role`.
    func textRole(_ role: TextRole) -> some View {
        font(role.font).foregroundStyle(role.style)
    }

    /// The monospaced font of a terminal preview line at `size` points, in the primary color: the text of a
    /// pane as it is, with no color of its own. The size is computed from the card's width, so it is a parameter.
    func terminalPreviewText(size: CGFloat) -> some View {
        font(.system(size: size, design: .monospaced)).foregroundStyle(HierarchicalShapeStyle.primary)
    }
}

extension TextRole {
    /// The body role's font and color for an AppKit text view, which SwiftUI's `.textRole` cannot style, such as
    /// `PasteImageTextEditor`. The same system body font and primary label color as `.body`.
    static var appKitBodyFont: NSFont { NSFont.preferredFont(forTextStyle: .body) }
    static var appKitBodyColor: NSColor { NSColor.labelColor }
    /// The AppKit font of a text role, for a text view that draws its own text: the body font, or the title3
    /// font of `noteTitle`, the same font SwiftUI's `.textRole` gives the role.
    var appKitFont: NSFont {
        switch self {
        case .noteTitle: NSFont.preferredFont(forTextStyle: .title3)
        default: TextRole.appKitBodyFont
        }
    }
    /// The placeholder color for an AppKit text view, which `.textRole(.placeholder)` cannot style.
    static var appKitPlaceholderColor: NSColor { NSColor.placeholderTextColor }
}
