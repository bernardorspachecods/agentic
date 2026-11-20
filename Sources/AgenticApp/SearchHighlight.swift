import SwiftUI

/// Renders a text with its search matches highlighted. The ranges come from Core (`SearchMatches`); this
/// only paints them with the design system's highlight, and computes nothing.
enum SearchHighlight {
    static func attributed(_ text: String, matches: [Range<String.Index>]) -> AttributedString {
        var result = AttributedString(text)
        for range in matches {
            guard let target = Range(range, in: result) else { continue }
            result[target].backgroundColor = DesignSystem.searchHighlight
            result[target].foregroundColor = DesignSystem.searchHighlightText
        }
        return result
    }
}
