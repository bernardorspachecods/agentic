import Foundation

public struct PanePreview: Equatable, Sendable {
    public static let defaultMaxLines = 20

    public let lines: [String]
    public let width: Int

    public init(lines: [String], width: Int) {
        self.lines = lines
        self.width = width
    }

    public static func build(text: String, widthText: String, maxLines: Int = defaultMaxLines) -> PanePreview {
        var lines = text.split(separator: "\n", omittingEmptySubsequences: false).map { trimmingTrailing(String($0)) }
        lines = withoutInputBox(lines)
        while let last = lines.last, last.isEmpty {
            lines.removeLast()
        }
        let kept = Array(lines.suffix(max(0, maxLines)))
        let parsed = Int(widthText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        let width = parsed > 0 ? parsed : (kept.map(\.count).max() ?? 0)
        return PanePreview(lines: kept, width: width)
    }

    static func withoutInputBox(_ lines: [String]) -> [String] {
        guard let prompt = lines.lastIndex(where: { isPrompt($0) }),
              prompt > 0, isRule(lines[prompt - 1]) else { return lines }
        return Array(lines[..<(prompt - 1)])
    }

    private static func isPrompt(_ line: String) -> Bool {
        line.trimmingCharacters(in: .whitespaces).hasPrefix("\u{276F}")
    }

    private static func isRule(_ line: String) -> Bool {
        let text = line.trimmingCharacters(in: .whitespaces)
        let horizontal = Character("\u{2500}")
        guard text.hasPrefix(String(repeating: horizontal, count: ruleMinimumLength)) else { return false }
        return !text.contains { joints.contains($0) }
    }

    private static let ruleMinimumLength = 10

    private static let joints: Set<Character> = ["┌", "┐", "└", "┘", "├", "┤", "┬", "┴", "┼", "│"]

    private static func trimmingTrailing(_ line: String) -> String {
        var trimmed = Substring(line)
        while let last = trimmed.last, last.isWhitespace {
            trimmed.removeLast()
        }
        return String(trimmed)
    }
}
