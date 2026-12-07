import Foundation

public enum TaskPrompt {
    public static func text(
        title: String, body: String,
        mode: TaskMode = .free,
        extraText: String = "", images: [String] = []
    ) -> String {
        let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
        var sections = startsWithTitle(trimmed, title: title)
            ? ["\(mode.promptPrefix)\(trimmed)"]
            : ["\(mode.promptPrefix)\(title)"] + (trimmed.isEmpty ? [] : [trimmed])
        let extra = extraText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !extra.isEmpty {
            sections.append(extra)
        }
        if !images.isEmpty {
            sections.append("Images (open each file to see it):\n" + images.map { "- \($0)" }.joined(separator: "\n"))
        }
        return sections.joined(separator: "\n\n") + "\n"
    }

    private static func startsWithTitle(_ body: String, title: String) -> Bool {
        let wanted = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !wanted.isEmpty, let first = body.split(separator: "\n", maxSplits: 1).first else { return false }
        return first.trimmingCharacters(in: .whitespaces).hasPrefix(wanted)
    }
}
