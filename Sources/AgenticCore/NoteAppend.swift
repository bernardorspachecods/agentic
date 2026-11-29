import Foundation

/// Adds one line to a section of a Markdown notes text. Pure: the text is the input, nothing is read from disk.
///
/// A section is a heading (`#` to `######`, a space, then text) whose trimmed text equals the section name,
/// ignoring case; the first match wins. Its body runs to the next heading of the same or a higher level, or to
/// the end. Headings inside a fenced code block are not headings.
///
/// A two-part section `Parent > Child` looks for the child only inside its parent's body. See `appending`.
public enum NoteAppend {
    /// The text with `line` added after the last non-blank line of the section, or in a new `### section`
    /// at the end when no section matches. Every other line is kept as it was. The result ends with a newline.
    ///
    /// For `Parent > Child` (split at the first `>`, each part trimmed): the line goes after the child's last
    /// non-blank line. A missing child is added at the end of the parent's body, after a blank line, as a heading
    /// one level below the parent. A missing parent is added with the child, as `## Parent` and `### Child` and
    /// the line, at the end of the text or, when `newParentAtTop` is true, at its start followed by a blank line.
    public static func appending(line: String, toSection section: String, in text: String,
                                 newParentAtTop: Bool = false) -> String {
        var lines = text.components(separatedBy: "\n")
        if text.isEmpty {
            lines = []
        } else if lines.last == "" {
            lines.removeLast()
        }
        let headings = headingLines(lines)
        if let arrow = section.firstIndex(of: ">") {
            let parent = section[..<arrow].trimmingCharacters(in: .whitespaces)
            let child = section[section.index(after: arrow)...].trimmingCharacters(in: .whitespaces)
            return appendingChild(line: line, child: child, parent: parent, text: text, lines: lines,
                                  headings: headings, newParentAtTop: newParentAtTop)
        }
        guard let start = sectionStart(section, in: headings, within: headings.indices),
              let level = headings[start]?.level else {
            return appendingBlock("### \(section)\n\(line)\n", to: text)
        }
        let end = sectionEnd(from: start, level: level, in: headings, limit: lines.count)
        lines.insert(line, at: insertionPoint(after: start, end: end, in: lines))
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

    /// The first heading within `range` whose text matches `name` ignoring case, or nil.
    private static func sectionStart(_ name: String, in headings: [Heading?], within range: Range<Int>) -> Int? {
        let wanted = name.trimmingCharacters(in: .whitespaces).lowercased()
        return range.first(where: { headings[$0]?.text.lowercased() == wanted })
    }

    /// The index of the next heading of `level` or higher after `start`, or `limit` when there is none before it.
    private static func sectionEnd(from start: Int, level: Int, in headings: [Heading?], limit: Int) -> Int {
        (start + 1..<limit).first(where: { (headings[$0]?.level ?? 7) <= level }) ?? limit
    }

    /// The index at which a line goes: after the last non-blank line of `start+1..<end`, or right after `start`.
    private static func insertionPoint(after start: Int, end: Int, in lines: [String]) -> Int {
        (lines[(start + 1)..<end].lastIndex(where: { !isBlank($0) }) ?? start) + 1
    }

    /// Adds the line under `Parent > Child`: inside the child's body, or as a new child in the parent, or as a new parent.
    private static func appendingChild(line: String, child: String, parent: String, text: String, lines: [String],
                                       headings: [Heading?], newParentAtTop: Bool) -> String {
        guard let start = sectionStart(parent, in: headings, within: headings.indices),
              let level = headings[start]?.level else {
            return appendingNewParent(line: line, parent: parent, child: child, to: text, atTop: newParentAtTop)
        }
        let end = sectionEnd(from: start, level: level, in: headings, limit: lines.count)
        var result = lines
        if let childStart = sectionStart(child, in: headings, within: (start + 1)..<end),
           let childLevel = headings[childStart]?.level {
            let childEnd = sectionEnd(from: childStart, level: childLevel, in: headings, limit: end)
            result.insert(line, at: insertionPoint(after: childStart, end: childEnd, in: lines))
        } else {
            let heading = String(repeating: "#", count: min(level + 1, 6)) + " " + child
            result.insert(contentsOf: ["", heading, line], at: insertionPoint(after: start, end: end, in: lines))
        }
        return result.joined(separator: "\n") + "\n"
    }

    /// Adds `## parent`, `### child` and the line, at the end or at the start of the text.
    private static func appendingNewParent(line: String, parent: String, child: String, to text: String,
                                           atTop: Bool) -> String {
        let block = "## \(parent)\n### \(child)\n\(line)\n"
        guard atTop else { return appendingBlock(block, to: text) }
        return text.isEmpty ? block : block + "\n" + text
    }

    /// Adds `block` (whole lines, ending with a newline) at the end, after one blank line unless the text already ends with one.
    private static func appendingBlock(_ block: String, to text: String) -> String {
        var base = text
        if !base.isEmpty {
            if !base.hasSuffix("\n") { base += "\n" }
            let previousLine = base.dropLast().components(separatedBy: "\n").last ?? ""
            if !isBlank(previousLine) { base += "\n" }
        }
        return base + block
    }
}
