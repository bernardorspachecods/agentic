import Foundation

public enum TaskTitle {
    public static let maxLength = 120

    public static func clean(_ raw: String) throws -> String {
        let words = raw.split(whereSeparator: \.isWhitespace)
        guard !words.isEmpty else { throw TaskError.blankTitle }
        var title = String(words.joined(separator: " ").prefix(maxLength))
        while title.hasSuffix(" ") {
            title.removeLast()
        }
        return title
    }

    public static func fromSelection(_ text: String) -> String? {
        for line in text.split(whereSeparator: \.isNewline) {
            let withoutImages = PromptImages.removingReferences(from: String(line))
            if let title = try? clean(String(stripMarkers(withoutImages[...]))) {
                return title
            }
        }
        return nil
    }

    private static func stripMarkers(_ line: Substring) -> Substring {
        var rest = line.drop(while: \.isWhitespace)
        while let next = dropMarker(rest) {
            rest = next.drop(while: \.isWhitespace)
        }
        return rest
    }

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

    private static func afterMarker(_ rest: Substring) -> Substring? {
        guard rest.first.map({ $0.isWhitespace }) ?? true else { return nil }
        return rest
    }
}
