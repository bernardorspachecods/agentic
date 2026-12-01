import Foundation

public enum TaskPrompt {
    public static func text(
        title: String, body: String,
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
        sections.append(roles(sessionRole: sessionRole, other: other))
        return sections.joined(separator: "\n\n") + "\n"
    }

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
