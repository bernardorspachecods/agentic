import Foundation

/// The one title rule for tasks. Later units (the app, the CLI) reuse it rather than trim titles themselves.
public enum TaskTitle {
    public static let maxLength = 120

    /// Trimmed, every run of whitespace (newlines included) as one space, at most 120 characters.
    /// Throws `blankTitle` when nothing is left.
    public static func clean(_ raw: String) throws -> String {
        let words = raw.split(whereSeparator: \.isWhitespace)
        guard !words.isEmpty else { throw TaskError.blankTitle }
        var title = String(words.joined(separator: " ").prefix(maxLength))
        while title.hasSuffix(" ") {
            title.removeLast()
        }
        return title
    }

    /// The title of a to-do made from selected text: the first line that has text once its image references and
    /// its leading Markdown markers are removed, cut by `clean`. Nil when no line has text.
    public static func fromSelection(_ text: String) -> String? {
        for line in text.split(whereSeparator: \.isNewline) {
            let withoutImages = PromptImages.removingReferences(from: String(line))
            if let title = try? clean(String(stripMarkers(withoutImages[...]))) {
                return title
            }
        }
        return nil
    }

    /// Removes the markers at the start of a line, repeated: `#` headings, `-`, `*` and `>`, a number
    /// and a dot, and a task box `[ ]`, `[x]` or `[X]`. A marker counts only when a space or the end follows it.
    private static func stripMarkers(_ line: Substring) -> Substring {
        var rest = line.drop(while: \.isWhitespace)
        while let next = dropMarker(rest) {
            rest = next.drop(while: \.isWhitespace)
        }
        return rest
    }

    /// The text after one marker at the start of `text`, or nil when `text` starts with no marker.
    private static func dropMarker(_ text: Substring) -> Substring? {
        if let first = text.first, "-*>".contains(first) {
            return afterMarker(text.dropFirst())
        }
        let hashes = text.prefix(while: { $0 == "#" })
        if !hashes.isEmpty {
            return afterMarker(text.dropFirst(hashes.count))
        }
        let digits = text.prefix(while: { $0.isASCII && $0.isNumber })
        if !digits.isEmpty, text.dropFirst(digits.count).first == "." {
            return afterMarker(text.dropFirst(digits.count + 1))
        }
        for box in ["[ ]", "[x]", "[X]"] where text.hasPrefix(box) {
            return afterMarker(text.dropFirst(box.count))
        }
        return nil
    }

    /// `rest` when it is empty or starts with a space; nil otherwise, so `*emphasis*` keeps its star.
    private static func afterMarker(_ rest: Substring) -> Substring? {
        guard rest.first.map({ $0.isWhitespace }) ?? true else { return nil }
        return rest
    }
}
