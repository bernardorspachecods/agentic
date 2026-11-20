import Foundation
import AgenticCore

/// The highlight ranges of a search query (`SearchMatches`): the words, repeats, case, accents, overlaps and blanks.
func searchMatchesChecks() -> [Outcome] {
    /// The matched text of each range, in order.
    func hits(_ query: String, _ text: String) -> [String] {
        SearchMatches.ranges(of: query, in: text).map { String(text[$0]) }
    }
    /// The offsets, in characters, of each range's start, in order.
    func starts(_ query: String, _ text: String) -> [Int] {
        SearchMatches.ranges(of: query, in: text).map { text.distance(from: text.startIndex, to: $0.lowerBound) }
    }

    return [
        expectEqual("search matches: one word is found in every place it occurs",
                    hits("login", "Login page, login again"), ["Login", "login"]),
        expectEqual("search matches: several words are each found, in text order",
                    hits("cache stale", "stale data, cache miss"), ["stale", "cache"]),
        expectEqual("search matches: a word found twice gives two ranges",
                    starts("ab", "ab xab ab"), [0, 4, 7]),
        expectEqual("search matches: case is ignored in both directions",
                    hits("LOGIN", "login Login"), ["login", "Login"]),
        expectEqual("search matches: a plain query finds an accented text",
                    hits("cafe", "Café da manhã"), ["Café"]),
        expectEqual("search matches: an accented query finds a plain text",
                    hits("café", "cafe and CAFÉ"), ["cafe", "CAFÉ"]),
        expectEqual("search matches: overlapping words are merged into one range",
                    hits("ana nan", "banana"), ["anan"]),
        expectEqual("search matches: a word inside another word's match is not repeated",
                    hits("ana ana", "banana"), ["ana"]),
        expectEqual("search matches: ranges that only touch stay separate",
                    hits("ab cd", "abcd"), ["ab", "cd"]),
        expectEqual("search matches: a blank query gives no ranges",
                    hits("   ", "some text"), []),
        expectEqual("search matches: an empty query gives no ranges",
                    hits("", "some text"), []),
        expectEqual("search matches: a word with no occurrence gives no ranges",
                    hits("missing", "some text"), []),
        expectEqual("search matches: an empty text gives no ranges",
                    hits("text", ""), []),
    ]
}
