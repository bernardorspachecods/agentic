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
}
