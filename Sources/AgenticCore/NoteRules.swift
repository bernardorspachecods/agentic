import Foundation

public enum NoteRules {
    public static let untitledTitle = "Untitled"
    static let noteExtension = "md"

    static func isValidID(_ id: String) -> Bool {
        !id.isEmpty && id != "." && !id.contains("/") && !id.contains("..") && !id.contains("\0")
    }

    public static func isRepoNoteName(_ name: String) -> Bool {
        if name == "notes" { return true }
        guard name.hasPrefix("notes") else { return false }
        let digits = name.dropFirst("notes".count)
        guard digits.allSatisfy({ $0.isASCII && $0.isNumber }), let first = digits.first, first != "0" else {
            return false
        }
        return digits != "1"
    }

    private static let blockMarkers = ["- [ ] ", "- [x] ", "- ", "* ", "+ ", "> "]
    private static let inlineMarkers = ["**", "__", "~~", "`"]

    public static func title(of text: String) -> String {
        for line in text.components(separatedBy: .newlines) {
            if let title = titleText(ofLine: line) {
                return title
            }
        }
        return untitledTitle
    }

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

    public static func isBlank(_ text: String) -> Bool {
        text.allSatisfy { $0.isWhitespace }
    }

    private static func trimmed<S: StringProtocol>(_ text: S) -> String {
        String(text).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    public static func matches(_ query: String, text: String) -> Bool {
        let words = fold(query).split(whereSeparator: { $0.isWhitespace }).map(String.init)
        let haystack = fold(text)
        return words.allSatisfy { haystack.contains($0) }
    }

    static func imageExtension(_ raw: String) throws -> String {
        let cleaned = fold(raw).filter { $0.isASCII && ($0.isLetter || $0.isNumber) }
        guard !cleaned.isEmpty else {
            throw NotesError.invalidImageExtension(raw)
        }
        return cleaned
    }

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
