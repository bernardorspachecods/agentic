import Foundation

/// The image references of task text: `![alt](destination)` in Markdown. Pure: it resolves paths and writes nothing.
/// A destination with a title, an angle-bracket destination and a destination with a non-file scheme are left alone
/// by the rewrite; `paths` skips the non-file schemes too.
public enum PromptImages {
    /// One `![alt](destination)` in a text, with its place in the text's UTF-16 units.
    private struct Reference {
        let range: NSRange
        let destination: String
    }

    /// `![alt](destination)`: the destination is one run of non-space characters that does not start with `<`,
    /// and the reference ends right after it, so a titled reference does not match.
    private static let referencePattern = try! NSRegularExpression(pattern: #"!\[[^\]]*\]\(([^)\s<][^)\s]*)\)"#)

    /// The text with every relative image destination replaced by the absolute path `root/destination`, standardized.
    public static func absolutized(_ markdown: String, root: URL) -> String {
        let text = markdown as NSString
        var result = ""
        var cursor = 0
        for reference in references(in: markdown) {
            result += text.substring(with: NSRange(location: cursor, length: reference.range.location - cursor))
            let whole = text.substring(with: reference.range) as NSString
            let destinationRange = whole.range(of: reference.destination, options: .backwards)
            let rewritten: String
            if isRelative(reference.destination) {
                let absolute = absolutePath(reference.destination, root: root)
                rewritten = whole.replacingCharacters(in: destinationRange, with: absolute)
            } else {
                rewritten = whole as String
            }
            result += rewritten
            cursor = reference.range.location + reference.range.length
        }
        result += text.substring(from: cursor)
        return result
    }

    /// The absolute paths of the image references in `text`, in order of first appearance, without duplicates.
    /// Relative destinations are resolved against `root`, absolute ones are kept, `file://` URLs become their paths,
    /// and references with any other scheme (http, https) are skipped.
    public static func paths(in text: String, root: URL) -> [String] {
        var seen = Set<String>()
        var paths = [String]()
        for reference in references(in: text) {
            guard let path = filePath(for: reference.destination, root: root), seen.insert(path).inserted else { continue }
            paths.append(path)
        }
        return paths
    }

    /// The text with every image reference removed. Used by the task title rule, which ignores images.
    public static func removingReferences(from text: String) -> String {
        let source = text as NSString
        var result = ""
        var cursor = 0
        for reference in references(in: text) {
            result += source.substring(with: NSRange(location: cursor, length: reference.range.location - cursor))
            cursor = reference.range.location + reference.range.length
        }
        result += source.substring(from: cursor)
        return result
    }

    // MARK: - Private

    private static func references(in text: String) -> [Reference] {
        let source = text as NSString
        let matches = referencePattern.matches(in: text, range: NSRange(location: 0, length: source.length))
        return matches.map { match in
            Reference(range: match.range, destination: source.substring(with: match.range(at: 1)))
        }
    }

    /// True for a destination with no scheme and no leading slash.
    private static func isRelative(_ destination: String) -> Bool {
        !destination.hasPrefix("/") && scheme(of: destination) == nil
    }

    /// The scheme of a destination (`https`, `file`), or nil when it has none.
    private static func scheme(of destination: String) -> String? {
        guard let colon = destination.firstIndex(of: ":") else { return nil }
        let candidate = destination[..<colon]
        let isScheme = candidate.first.map { $0.isASCII && $0.isLetter } == true
            && candidate.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || "+.-".contains($0)) }
        return isScheme ? String(candidate).lowercased() : nil
    }

    /// The absolute file path of a destination, or nil for a non-file scheme.
    private static func filePath(for destination: String, root: URL) -> String? {
        if let scheme = scheme(of: destination) {
            guard scheme == "file", let url = URL(string: destination) else { return nil }
            return url.standardizedFileURL.path
        }
        return absolutePath(destination, root: root)
    }

    /// `destination` as an absolute path: kept when it starts with a slash, else resolved against `root`.
    private static func absolutePath(_ destination: String, root: URL) -> String {
        if destination.hasPrefix("/") {
            return URL(fileURLWithPath: destination).standardizedFileURL.path
        }
        return root.appendingPathComponent(destination).standardizedFileURL.path
    }
}
