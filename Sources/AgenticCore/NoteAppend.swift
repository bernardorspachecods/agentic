import Foundation

public enum NoteAppend {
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

    private struct Heading {
        let level: Int
        let text: String
    }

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

    private static func sectionStart(_ name: String, in headings: [Heading?], within range: Range<Int>) -> Int? {
        let wanted = name.trimmingCharacters(in: .whitespaces).lowercased()
        return range.first(where: { headings[$0]?.text.lowercased() == wanted })
    }

    private static func sectionEnd(from start: Int, level: Int, in headings: [Heading?], limit: Int) -> Int {
        (start + 1..<limit).first(where: { (headings[$0]?.level ?? 7) <= level }) ?? limit
    }

    private static func insertionPoint(after start: Int, end: Int, in lines: [String]) -> Int {
        (lines[(start + 1)..<end].lastIndex(where: { !isBlank($0) }) ?? start) + 1
    }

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

    private static func appendingNewParent(line: String, parent: String, child: String, to text: String,
                                           atTop: Bool) -> String {
        let block = "## \(parent)\n### \(child)\n\(line)\n"
        guard atTop else { return appendingBlock(block, to: text) }
        return text.isEmpty ? block : block + "\n" + text
    }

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
