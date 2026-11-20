import Foundation

/// The rules every note and image operation shares. Each rule is defined once here.
public enum NoteRules {
    /// Title of a note with no text on any line.
    public static let untitledTitle = "Untitled"
    static let noteExtension = "md"

    /// A note id names one file directly inside the root: non-empty, no `/`, no `..`, not `.`.
    static func isValidID(_ id: String) -> Bool {
        !id.isEmpty && id != "." && !id.contains("/") && !id.contains("..") && !id.contains("\0")
    }

    /// True for `notes` and `notes<N>` with N a decimal integer of 2 or more, written without leading
    /// zeros. Exact and case-sensitive. The one rule for what a repository notes file may be called.
    public static func isRepoNoteName(_ name: String) -> Bool {
        if name == "notes" { return true }
        guard name.hasPrefix("notes") else { return false }
        let digits = name.dropFirst("notes".count)
        guard digits.allSatisfy({ $0.isASCII && $0.isNumber }), let first = digits.first, first != "0" else {
            return false
        }
        return digits != "1"
    }

    /// Block markers removed from the start of a line, repeated as needed. Longer markers come first.
    private static let blockMarkers = ["- [ ] ", "- [x] ", "- ", "* ", "+ ", "> "]
    /// Inline markers removed wherever they appear in a title.
    private static let inlineMarkers = ["**", "__", "~~", "`"]

    /// The first line that has text once its markers are removed, or the untitled constant.
    public static func title(of text: String) -> String {
        for line in text.components(separatedBy: .newlines) {
            if let title = titleText(ofLine: line) {
                return title
            }
        }
        return untitledTitle
    }

    /// The title a single line gives: leading `#` and whitespace, block markers, inline markers and
    /// one leading or trailing `*` or `_` removed. Nil when nothing is left.
    static func titleText(ofLine line: String) -> String? {
        var text = trimmed(line.drop(while: { $0 == "#" || $0.isWhitespace }))
        var stripped = true
        while stripped {
            stripped = false
            for marker in blockMarkers where text.hasPrefix(marker) {
                text = trimmed(text.dropFirst(marker.count))
                stripped = true
                break
            }
        }
        for marker in inlineMarkers {
            text = text.replacingOccurrences(of: marker, with: "")
        }
        if text.first == "*" || text.first == "_" {
            text.removeFirst()
        }
        if text.last == "*" || text.last == "_" {
            text.removeLast()
        }
        let result = trimmed(text)
        return result.isEmpty ? nil : result
    }

    /// True when the text has no character except whitespace. The one blank test of the app.
    public static func isBlank(_ text: String) -> Bool {
        text.allSatisfy { $0.isWhitespace }
    }

    private static func trimmed<S: StringProtocol>(_ text: S) -> String {
        String(text).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Lowercase and without diacritics, so search and file names compare the same way.
    static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    /// True when every word of `query` is found in `text`, case- and diacritic-insensitively, in any
    /// order. A blank query matches every text. The one word-match rule of the app's search.
    public static func matches(_ query: String, text: String) -> Bool {
        let words = fold(query).split(whereSeparator: { $0.isWhitespace }).map(String.init)
        let haystack = fold(text)
        return words.allSatisfy { haystack.contains($0) }
    }

    /// Keeps letters and digits, lowercased, for an image extension.
    static func imageExtension(_ raw: String) throws -> String {
        let cleaned = fold(raw).filter { $0.isASCII && ($0.isLetter || $0.isNumber) }
        guard !cleaned.isEmpty else {
            throw NotesError.invalidImageExtension(raw)
        }
        return cleaned
    }

    /// Makes a file name part safe for a Markdown image path: lowercase, and every run of
    /// characters outside `a-z 0-9 . -` becomes one `-`.
    static func safeNamePart(_ raw: String) -> String {
        let allowed = Set("abcdefghijklmnopqrstuvwxyz0123456789.-")
        var result = ""
        var inRun = false
        for character in fold(raw) {
            if allowed.contains(character) {
                result.append(character)
                inRun = false
            } else if !inRun {
                result.append("-")
                inRun = true
            }
        }
        return result
    }
}
