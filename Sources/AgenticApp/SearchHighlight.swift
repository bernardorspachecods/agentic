import SwiftUI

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
