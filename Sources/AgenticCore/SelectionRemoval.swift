import Foundation

public enum SelectionRemoval {
    public enum Outcome: Equatable {
        case remove
        case keptByChoice
        case keptDescriptionChanged
    }

    public static func outcome(removes: Bool, description: String, draftBody: String) -> Outcome {
        guard removes else { return .keptByChoice }
        return self.description(description, contains: draftBody) ? .remove : .keptDescriptionChanged
    }

    public static func removing(_ selected: String, range: NSRange, from text: String) -> String? {
        guard !selected.isEmpty else { return nil }
        let source = text as NSString
        if holds(selected, at: range, in: text) {
            return source.replacingCharacters(in: range, with: "")
        }
        let found = occurrences(of: selected, in: text)
        guard found.count == 1, let only = found.first else { return nil }
        return source.replacingCharacters(in: only, with: "")
    }

    public static func holds(_ selected: String, at range: NSRange, in text: String) -> Bool {
        let source = text as NSString
        guard !selected.isEmpty, range.location >= 0, range.length == selected.utf16.count,
              NSMaxRange(range) <= source.length else { return false }
        return source.substring(with: range).utf16.elementsEqual(selected.utf16)
    }

    public static func description(_ description: String, contains draftBody: String) -> Bool {
        draftBody.isEmpty || (description as NSString).range(of: draftBody, options: .literal).location != NSNotFound
    }

    private static func occurrences(of selected: String, in text: String) -> [NSRange] {
        let source = text as NSString
        var found: [NSRange] = []
        var start = 0
        while start < source.length {
            let hit = source.range(
                of: selected, options: .literal, range: NSRange(location: start, length: source.length - start)
            )
            guard hit.location != NSNotFound else { break }
            found.append(hit)
            start = hit.location + 1
        }
        return found
    }
}
