import Foundation

/// The text the agent reads for one task. Pure: it builds the text and writes nothing.
public enum TaskPrompt {
    /// The prompt of a task started through `bkf`: the mode prefix and the title on the first line, the body (when not empty, and without a first line that only repeats the title),
    /// the extra text (when not empty, trimmed, after the body), the image paths (when not empty, one list item each),
    /// the source (when set) and the description of the other role.
    /// The extra text is part of this prompt only; the task never stores it. It names no folder and no command: the session
    /// starts in the task's worktree, and the `bkf` task hook gives the agent its signals.
    public static func text(
        title: String, body: String, source: String?,
        sessionRole: SessionRole = .implementer, other: RoleChoice? = nil, mode: TaskMode = .free,
        extraText: String = "", images: [String] = []
    ) -> String {
        var sections = ["\(mode.promptPrefix)Task: \(title)"]
        let trimmed = bodyWithoutTitle(body, title: title)
        if !trimmed.isEmpty {
            sections.append(trimmed)
        }
        let extra = extraText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !extra.isEmpty {
            sections.append(extra)
        }
        if !images.isEmpty {
            sections.append("Images (open each file to see it):\n" + images.map { "- \($0)" }.joined(separator: "\n"))
        }
        if let source, !source.isEmpty {
            sections.append("Source: \(source)")
        }
        sections.append(roles(sessionRole: sessionRole, other: other))
        return sections.joined(separator: "\n\n") + "\n"
    }

    // MARK: - Private

    /// The body trimmed, without a first line that only repeats the title: a task made from one text has the
    /// text as its title and as its body, and the agent would read it twice.
    private static func bodyWithoutTitle(_ body: String, title: String) -> String {
        let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
        let lines = trimmed.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false)
        let wanted = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = lines.first, !wanted.isEmpty,
              first.trimmingCharacters(in: .whitespaces) == wanted else { return trimmed }
        return lines.count > 1 ? String(lines[1]).trimmingCharacters(in: .whitespacesAndNewlines) : ""
    }

    private static func roles(sessionRole: SessionRole, other: RoleChoice?) -> String {
        guard let other else {
            return "Review: no separate review was requested."
        }
        switch sessionRole {
        case .implementer:
            return "Reviewer: \(other.summary), independent of this session."
        case .reviewer:
            return "You are the reviewer. Implementer: \(other.summary): send the implementation to it and review its result."
        }
    }
}
