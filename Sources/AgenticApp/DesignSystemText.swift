import AppKit
import SwiftUI

enum TextRole {
    case body
    case bodySecondary
    case caption
    case captionSecondary
    case groupTitle
    case subtitle
    case explanation
    case menuRow
    case menuRowDisabled
    case menuRowHighlighted
    case placeholder

    var font: Font {
        switch self {
        case .body, .bodySecondary, .menuRow, .menuRowDisabled, .menuRowHighlighted, .placeholder:
            return .body
        case .caption, .captionSecondary:
            return .caption
        case .groupTitle:
            return .caption.weight(.semibold)
        case .subtitle:
            return .subheadline.weight(.semibold)
        case .explanation:
            return .callout
        }
    }

    var style: AnyShapeStyle {
        switch self {
        case .body, .caption, .subtitle:
            return AnyShapeStyle(HierarchicalShapeStyle.primary)
        case .bodySecondary, .captionSecondary, .groupTitle, .explanation:
            return AnyShapeStyle(HierarchicalShapeStyle.secondary)
        case .menuRow:
            return AnyShapeStyle(Color.primary)
        case .menuRowDisabled:
            return AnyShapeStyle(Color.secondary)
        case .menuRowHighlighted:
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
}

extension TextRole {
    static var appKitBodyFont: NSFont { NSFont.preferredFont(forTextStyle: .body) }
    static var appKitBodyColor: NSColor { NSColor.labelColor }
}
