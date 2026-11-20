import Foundation

/// The text the agent reads for one task. Pure: it builds the text and writes nothing.
public enum TaskPrompt {
    /// The prompt of a task started through `bkf`: the mode prefix and the title on the first line, the body (when not empty),
    /// the source (when set) and the reviewer. It names no folder and no command: the session starts in the
    /// task's worktree, and the `bkf` task hook gives the agent its signals.
    public static func text(title: String, body: String, source: String?, reviewer: String, mode: TaskMode = .free) -> String {
        var sections = ["\(mode.promptPrefix)Task: \(title)"]
        let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            sections.append(trimmed)
        }
        if let source, !source.isEmpty {
            sections.append("Source: \(source)")
        }
        sections.append(review(reviewer))
        return sections.joined(separator: "\n\n") + "\n"
    }

    // MARK: - Private

    private static func review(_ reviewer: String) -> String {
        reviewer.isEmpty
            ? "Review: no separate review was requested."
            : "Reviewer: \(reviewer)."
    }
}
