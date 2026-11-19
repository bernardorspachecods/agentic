import Foundation

/// The entries of one backlog file. Pure: the text is the input, nothing is read from disk.
///
/// A leading frontmatter block is skipped. An entry starts at each `### ` heading outside a fenced code
/// block; its body runs to the next heading of level 1 to 3 outside a fence, or to the end.
public enum BacklogParser {
    public static func entries(markdown: String, file: String) -> [BacklogEntry] {
        let lines = markdown
            .split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
            .map(String.init)
        var sections = [(heading: String, body: [String])]()
        var current: (heading: String, body: [String])?
        var inFence = false
        for line in lines.dropFirst(frontmatterLength(lines)) {
            if isFenceMarker(line) {
                inFence.toggle()
                current?.body.append(line)
                continue
            }
            if !inFence, let (level, text) = heading(line) {
                if let finished = current { sections.append(finished) }
                current = level == 3 && !text.isEmpty ? (text, []) : nil
                continue
            }
            current?.body.append(line)
        }
        if let finished = current { sections.append(finished) }

        var seen = [String: Int]()
        return sections.map { section in
            let count = (seen[section.heading] ?? 0) + 1
            seen[section.heading] = count
            let suffix = count == 1 ? "" : "~\(count)"
            return BacklogEntry(
                file: file, heading: section.heading, body: trimBlankLines(section.body),
                key: "backlog:\(file)#\(section.heading)\(suffix)"
            )
        }
    }

    // MARK: - Private

    /// The number of lines in the frontmatter block: 0 when there is none (no closing `---` line).
    private static func frontmatterLength(_ lines: [String]) -> Int {
        guard lines.first == "---", let close = lines.dropFirst().firstIndex(of: "---") else { return 0 }
        return close + 1
    }

    private static func isFenceMarker(_ line: String) -> Bool {
        line.hasPrefix("```") || line.hasPrefix("~~~")
    }

    /// The level (1 to 3) and the cleaned text of a heading line; nil for any other line. The text is
    /// trimmed, and trailing `#` characters and spaces are removed.
    private static func heading(_ line: String) -> (level: Int, text: String)? {
        let hashes = line.prefix { $0 == "#" }.count
        guard (1...3).contains(hashes) else { return nil }
        let rest = line.dropFirst(hashes)
        guard rest.isEmpty || rest.first == " " else { return nil }
        var text = rest.trimmingCharacters(in: .whitespaces)
        while let last = text.last, last == "#" || last == " " {
            text.removeLast()
        }
        return (hashes, text.trimmingCharacters(in: .whitespaces))
    }

    /// Removes the blank lines at both ends and joins the rest with line feeds; inner lines are kept as is.
    private static func trimBlankLines(_ lines: [String]) -> String {
        let isBlank = { (line: String) in line.trimmingCharacters(in: .whitespaces).isEmpty }
        guard let first = lines.firstIndex(where: { !isBlank($0) }),
              let last = lines.lastIndex(where: { !isBlank($0) }) else { return "" }
        return lines[first...last].joined(separator: "\n")
    }
}
