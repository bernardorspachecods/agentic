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

    public static func written(_ body: String, prefill: String) -> String? {
        let text = body.trimmingCharacters(in: .whitespacesAndNewlines)
        let untouched = prefill.trimmingCharacters(in: .whitespacesAndNewlines)
        return NoteRules.isBlank(body) || text == untouched ? nil : body
    }

    public static func nameSource(body: String, prefill: String) -> String {
        let fixed = prefill.trimmingCharacters(in: .whitespacesAndNewlines)
        let text = body.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !fixed.isEmpty, text.hasPrefix(fixed) else { return body }
        let rest = String(text.dropFirst(fixed.count))
        return NoteRules.isBlank(rest) ? body : rest
    }
}
