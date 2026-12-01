import AppKit
import SwiftUI

enum TextRole {
    case body
    case bodySecondary
    case caption
    case captionSecondary
    case groupTitle
    case subtitle
    case sheetTitle
    case explanation
    case menuRow
    case menuRowDisabled
    case menuRowHighlighted
    case cardTitle
    case cardMeta
    case cardBody
    case devBadge
    case placeholder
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
    func textRole(_ role: TextRole) -> some View {
        font(role.font).foregroundStyle(role.style)
    }

    func terminalPreviewText(size: CGFloat) -> some View {
        font(.system(size: size, design: .monospaced)).foregroundStyle(HierarchicalShapeStyle.primary)
    }
}

extension TextRole {
    static var appKitBodyFont: NSFont { NSFont.preferredFont(forTextStyle: .body) }
    static var appKitBodyColor: NSColor { NSColor.labelColor }
    var appKitFont: NSFont {
        switch self {
        case .noteTitle: NSFont.preferredFont(forTextStyle: .title3)
        default: TextRole.appKitBodyFont
        }
    }
    static var appKitPlaceholderColor: NSColor { NSColor.placeholderTextColor }
}
