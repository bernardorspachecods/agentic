import Foundation

public enum SelectionRemoval {
    public static func removing(_ selected: String, range: NSRange, from text: String) -> String? {
        guard !selected.isEmpty else { return nil }
        let source = text as NSString
        if holds(selected, at: range, in: text) {
            return cutDroppingBlankLine(range, from: source)
        }
        let found = occurrences(of: selected, in: text)
        guard found.count == 1, let only = found.first else { return nil }
        return cutDroppingBlankLine(only, from: source)
    }

    private static func cutDroppingBlankLine(_ range: NSRange, from source: NSString) -> String {
        let removed = source.substring(with: range)
        let kept = source.replacingCharacters(in: range, with: "") as NSString
        guard !removed.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return kept as String }
        let line = kept.lineRange(for: NSRange(location: range.location, length: 0))
        var end = NSMaxRange(line)
        while end > line.location, isLineBreak(kept.character(at: end - 1)) { end -= 1 }
        let body = NSRange(location: line.location, length: end - line.location)
        guard kept.substring(with: body).trimmingCharacters(in: .whitespaces).isEmpty else { return kept as String }
        if NSMaxRange(line) > end || line.location == 0 { return kept.replacingCharacters(in: line, with: "") }
        var start = line.location - 1
        if kept.character(at: start) == 0x0A, start > 0, kept.character(at: start - 1) == 0x0D { start -= 1 }
        return kept.replacingCharacters(in: NSRange(location: start, length: end - start), with: "")
    }

    private static func isLineBreak(_ unit: unichar) -> Bool { unit == 0x0A || unit == 0x0D }

    public static func holds(_ selected: String, at range: NSRange, in text: String) -> Bool {
        let source = text as NSString
        guard !selected.isEmpty, range.location >= 0, range.length == selected.utf16.count,
              NSMaxRange(range) <= source.length else { return false }
        return source.substring(with: range).utf16.elementsEqual(selected.utf16)
    }

    private static func occurrences(of selected: String, in text: String) -> [NSRange] {
        let source = text as NSString
        var found: [NSRange] = []
        var start = 0
        while start < source.length {
            let hit = source.range(
                of: selected, options: .literal, range: NSRange(location: start, length: source.length - start)
            )
            guard hit.location != NSNotFound else { break }
            found.append(hit)
            start = hit.location + 1
        }
        return found
    }
}
