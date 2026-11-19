import Foundation

/// The Markdown text of one task: a front matter of `key: value` lines between two `---` lines,
/// then the body as is. Internal: `TaskStore` is the only caller.
enum TaskFile {
    /// The optional keys in the order they are written, with the card's value for each.
    private static func optionalFields(_ card: TaskCard) -> [(key: String, value: String?)] {
        [
            ("source", card.source), ("implementer", card.implementer), ("model", card.model),
            ("effort", card.effort), ("reviewer", card.reviewer), ("worktree", card.worktree),
            ("branch", card.branch), ("head", card.head), ("tmux-window", card.tmuxWindow),
            ("ready-note", card.readyNote),
        ]
    }

    /// The file text. A nil or empty optional value is omitted; a line break inside one becomes a space.
    static func serialize(_ card: TaskCard) throws -> String {
        guard TaskID.isValid(card.id) else { throw TaskError.invalidID(card.id) }
        guard card.repoID.contains(where: { !$0.isWhitespace }), !card.repoID.contains(where: \.isNewline) else {
            throw TaskError.invalidRepo(card.repoID)
        }
        let title = try TaskTitle.clean(card.title)
        var lines = [
            "id: \(card.id)",
            "repo: \(card.repoID)",
            "status: \(card.status.rawValue)",
            "title: \(title)",
            "created: \(timestamp(card.created))",
            "updated: \(timestamp(card.updated))",
        ]
        for field in optionalFields(card) {
            guard let value = field.value, !value.isEmpty else { continue }
            lines.append("\(field.key): \(singleLine(value))")
        }
        return (["---"] + lines + ["---"]).map { $0 + "\n" }.joined() + card.body
    }

    /// The card in `text`, which is the file named `fileName` (`<id>.md`). Throws `corruptFile(fileName)`
    /// when a required key is missing or invalid, the id differs from the file name, or the front matter is not closed.
    static func parse(_ text: String, fileName: String) throws -> TaskCard {
        let corrupt = TaskError.corruptFile(fileName)
        let lines = text.components(separatedBy: "\n")
        guard lines.first == "---", let close = lines.dropFirst().firstIndex(of: "---") else { throw corrupt }
        let fields = frontMatter(lines[1..<close])
        func required(_ key: String) throws -> String {
            guard let value = fields[key], !value.isEmpty else { throw corrupt }
            return value
        }
        let id = try required("id")
        guard TaskID.isValid(id), fileName == id + ".md" else { throw corrupt }
        let repo = try required("repo")
        guard repo.contains(where: { !$0.isWhitespace }) else { throw corrupt }
        guard let status = TaskStatus(rawValue: try required("status")) else { throw corrupt }
        guard let title = try? TaskTitle.clean(try required("title")) else { throw corrupt }
        guard let created = date(try required("created")), let updated = date(try required("updated")) else {
            throw corrupt
        }
        func optional(_ key: String) -> String? {
            guard let value = fields[key], !value.isEmpty else { return nil }
            return value
        }
        return TaskCard(
            id: id, repoID: repo, title: title, status: status,
            source: optional("source"), body: lines[(close + 1)...].joined(separator: "\n"),
            implementer: optional("implementer"), model: optional("model"), effort: optional("effort"),
            reviewer: optional("reviewer"), worktree: optional("worktree"), branch: optional("branch"),
            head: optional("head"), tmuxWindow: optional("tmux-window"), readyNote: optional("ready-note"),
            created: created, updated: updated
        )
    }

    /// Whole seconds, because the file stores whole seconds: a card made from `now` reads back equal to itself.
    static func wholeSeconds(_ date: Date) -> Date {
        Date(timeIntervalSince1970: floor(date.timeIntervalSince1970))
    }

    /// The first value of each key. Lines without a colon and unknown keys are simply not used.
    private static func frontMatter(_ lines: ArraySlice<String>) -> [String: String] {
        var fields = [String: String]()
        for line in lines {
            guard let colon = line.firstIndex(of: ":") else { continue }
            let key = line[..<colon].trimmingCharacters(in: .whitespaces)
            var value = String(line[line.index(after: colon)...])
            if value.hasPrefix(" ") {
                value.removeFirst()
            }
            if fields[key] == nil {
                fields[key] = value
            }
        }
        return fields
    }

    private static func singleLine(_ value: String) -> String {
        String(value.map { $0.isNewline ? Character(" ") : $0 })
    }

    private static func timestamp(_ date: Date) -> String {
        isoFormatter(fractional: false).string(from: date)
    }

    /// Accepts ISO 8601 with or without fractional seconds (a hand-written date may have them).
    private static func date(_ text: String) -> Date? {
        isoFormatter(fractional: false).date(from: text) ?? isoFormatter(fractional: true).date(from: text)
    }

    private static func isoFormatter(fractional: Bool) -> ISO8601DateFormatter {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = fractional
            ? [.withInternetDateTime, .withFractionalSeconds]
            : [.withInternetDateTime]
        return formatter
    }
}
