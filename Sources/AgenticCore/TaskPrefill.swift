import Foundation

public enum TaskPrefill {
    public static func opening(_ prefill: String) -> String? {
        let trimmed = prefill.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed + "\n\n"
    }

    public static func description(_ current: String, for choice: AddTaskChoice, prefill: String) -> String {
        guard let opening = opening(prefill) else { return current }
        if choice == .start { return NoteRules.isBlank(current) ? opening : current }
        return current == opening ? "" : current
    }

    /// The part of the body that names the task: what follows the prefill, so tasks do not share its first line.
    public static func nameSource(body: String, prefill: String) -> String {
        let fixed = prefill.trimmingCharacters(in: .whitespacesAndNewlines)
        let text = body.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !fixed.isEmpty, text.hasPrefix(fixed) else { return body }
        let rest = String(text.dropFirst(fixed.count))
        return NoteRules.isBlank(rest) ? body : rest
    }
}
