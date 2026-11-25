import Foundation

/// The text of one tmux pane as the board previews it: the last lines that hold text, and the pane's width in columns.
public struct PanePreview: Equatable, Sendable {
    /// How many lines a preview keeps when the caller does not say.
    public static let defaultMaxLines = 20

    public let lines: [String]
    /// The pane's width in columns.
    public let width: Int

    public init(lines: [String], width: Int) {
        self.lines = lines
        self.width = width
    }

    /// Builds the preview from captured plain text (`capture-pane -p`) and the pane's `#{pane_width}` text. Each line
    /// loses its trailing whitespace, Claude Code's input box and what follows it are cut (see `withoutInputBox`),
    /// blank lines at the end are dropped, and only the last `maxLines` lines are kept.
    /// A width that is not a positive integer becomes the character count of the longest kept line.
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

    /// The lines above Claude Code's input box. The box is the last line that starts with `❯` (after leading
    /// whitespace) and the rule line directly above it; the rule and every line after it are cut. Nothing is cut when
    /// there is no `❯` line or the line above it is not a rule, so a Codex pane or a plain shell keeps its text.
    static func withoutInputBox(_ lines: [String]) -> [String] {
        guard let prompt = lines.lastIndex(where: { isPrompt($0) }),
              prompt > 0, isRule(lines[prompt - 1]) else { return lines }
        return Array(lines[..<(prompt - 1)])
    }

    /// True for a line whose text, without leading whitespace, starts with the prompt glyph `❯`.
    private static func isPrompt(_ line: String) -> Bool {
        line.trimmingCharacters(in: .whitespaces).hasPrefix("\u{276F}")
    }

    /// True for a horizontal rule: at least ten box-drawing horizontals (U+2500) at the start of the trimmed text, and
    /// no box-drawing joint or vertical anywhere in it, so a table border is never taken for a rule.
    private static func isRule(_ line: String) -> Bool {
        let text = line.trimmingCharacters(in: .whitespaces)
        let horizontal = Character("\u{2500}")
        guard text.hasPrefix(String(repeating: horizontal, count: ruleMinimumLength)) else { return false }
        return !text.contains { joints.contains($0) }
    }

    /// The fewest horizontals that make a rule line.
    private static let ruleMinimumLength = 10

    /// The box-drawing corners, tees, crosses and verticals that a table border uses and a rule never does.
    private static let joints: Set<Character> = ["┌", "┐", "└", "┘", "├", "┤", "┬", "┴", "┼", "│"]

    /// The line without its trailing whitespace.
    private static func trimmingTrailing(_ line: String) -> String {
        var trimmed = Substring(line)
        while let last = trimmed.last, last.isWhitespace {
            trimmed.removeLast()
        }
        return String(trimmed)
    }
}
