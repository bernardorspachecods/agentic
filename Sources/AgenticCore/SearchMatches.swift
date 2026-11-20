import Foundation

/// Where a search query's words occur in a text, for the search highlight. The words are the ones
/// `NoteRules.matches` requires, and the case and accent rule is the same, so a highlighted text is
/// a text the search finds.
public enum SearchMatches {
    private static let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]

    /// The ranges, in `text`'s own indices, of every occurrence of every word of `query`. Overlapping
    /// occurrences are merged, so the ranges are sorted and do not overlap. A blank query gives none.
    public static func ranges(of query: String, in text: String) -> [Range<String.Index>] {
        let words = query.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        var found: [Range<String.Index>] = []
        for word in words {
            var start = text.startIndex
            while start < text.endIndex,
                  let range = text.range(of: word, options: options, range: start..<text.endIndex) {
                guard !range.isEmpty else { break }
                found.append(range)
                start = range.upperBound
            }
        }
        return merged(found)
    }

    /// Sorts the ranges and joins those that overlap. Ranges that only touch stay apart.
    private static func merged(_ ranges: [Range<String.Index>]) -> [Range<String.Index>] {
        var result: [Range<String.Index>] = []
        for range in ranges.sorted(by: { $0.lowerBound < $1.lowerBound }) {
            if let last = result.last, range.lowerBound < last.upperBound {
                result[result.count - 1] = last.lowerBound..<max(last.upperBound, range.upperBound)
            } else {
                result.append(range)
            }
        }
        return result
    }
}
