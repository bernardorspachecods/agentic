import Foundation

public enum TaskPrefill {
    public static func opening(_ prefill: String) -> String? {
        let fixed = trimmed(prefill)
        return fixed.isEmpty ? nil : fixed + "\n\n"
    }

    public static func description(_ current: String, for choice: AddTaskChoice, prefill: String) -> String {
        guard let opening = opening(prefill) else { return current }
        let below = textBelow(prefill, in: current)
        if choice == .start {
            if below != nil { return current }
            return NoteRules.isBlank(current) ? opening : opening + current
        }
        return below ?? current
    }

    public static func written(_ body: String, prefill: String) -> String? {
        NoteRules.isBlank(body) || trimmed(body) == trimmed(prefill) ? nil : body
    }

    public static func nameSource(body: String, prefill: String) -> String {
        guard let below = textBelow(prefill, in: body), !below.isEmpty else { return body }
        return below
    }

    private static func textBelow(_ prefill: String, in text: String) -> String? {
        let fixed = trimmed(prefill)
        let body = text.drop(while: \.isWhitespace)
        guard !fixed.isEmpty, body.hasPrefix(fixed) else { return nil }
        let rest = body.dropFirst(fixed.count)
        guard rest.first?.isWhitespace ?? true else { return nil }
        return String(rest.drop(while: \.isWhitespace))
    }

    private static func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
