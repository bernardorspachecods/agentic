import Foundation

/// Adds one line to a section of a Markdown notes text. Pure: the text is the input, nothing is read from disk.
///
/// A section is a heading (`#` to `######`, a space, then text) whose trimmed text equals the section name,
/// ignoring case; the first match wins. Its body runs to the next heading of the same or a higher level, or to
/// the end. Headings inside a fenced code block are not headings.
public enum NoteAppend {
    /// The text with `line` added after the last non-blank line of the section, or in a new `### section`
    /// at the end when no section matches. Every other line is kept as it was. The result ends with a newline.
    public static func appending(line: String, toSection section: String, in text: String) -> String {
        var lines = text.components(separatedBy: "\n")
        if text.isEmpty {
            lines = []
        } else if lines.last == "" {
            lines.removeLast()
        }
        let headings = headingLines(lines)
        let wanted = section.trimmingCharacters(in: .whitespaces).lowercased()
        guard let start = headings.indices.first(where: { headings[$0]?.text.lowercased() == wanted }),
              let level = headings[start]?.level else {
            return appendingSection(line: line, section: section, to: text)
        }
        let end = headings[(start + 1)...].firstIndex(where: { ($0?.level ?? 7) <= level }) ?? lines.count
        let insertAt = (lines[(start + 1)..<end].lastIndex(where: { !isBlank($0) }) ?? start) + 1
        lines.insert(line, at: insertAt)
        return lines.joined(separator: "\n") + "\n"
    }

    // MARK: - Private

    private struct Heading {
        let level: Int
        let text: String
    }

    /// The heading of each line: nil for every line that is not a heading, including lines inside a fence.
    private static func headingLines(_ lines: [String]) -> [Heading?] {
        var inFence = false
        return lines.map { line in
            if line.hasPrefix("```") || line.hasPrefix("~~~") {
                inFence.toggle()
                return nil
            }
            return inFence ? nil : heading(line)
        }
    }

    private static func heading(_ line: String) -> Heading? {
        let hashes = line.prefix { $0 == "#" }.count
        guard (1...6).contains(hashes) else { return nil }
        let rest = line.dropFirst(hashes)
        guard rest.isEmpty || rest.first == " " else { return nil }
        return Heading(level: hashes, text: rest.trimmingCharacters(in: .whitespaces))
    }

    private static func isBlank(_ line: String) -> Bool {
        line.trimmingCharacters(in: .whitespaces).isEmpty
    }

    /// Adds `### section` and the line at the end, after one blank line unless the text already ends with one.
    private static func appendingSection(line: String, section: String, to text: String) -> String {
        var base = text
        if !base.isEmpty {
            if !base.hasSuffix("\n") { base += "\n" }
            let previousLine = base.dropLast().components(separatedBy: "\n").last ?? ""
            if !isBlank(previousLine) { base += "\n" }
        }
        return base + "### \(section)\n\(line)\n"
    }
}
