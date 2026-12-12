import Foundation

public enum TaskPrompt {
    public static func text(
        heading: String? = nil, body: String,
        mode: TaskMode = .free,
        extraText: String = "", images: [String] = []
    ) -> String {
        let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
        let shownHeading = heading.flatMap { TaskTitle.fromSelection(trimmed)?.hasPrefix($0) == true ? nil : $0 }
        let extra = extraText.trimmingCharacters(in: .whitespacesAndNewlines)
        var sections = [shownHeading ?? "", trimmed, extra].filter { !$0.isEmpty }
        if !images.isEmpty {
            sections.append("Images (open each file to see it):\n" + images.map { "- \($0)" }.joined(separator: "\n"))
        }
        return mode.promptPrefix + sections.joined(separator: "\n\n") + "\n"
    }
}
