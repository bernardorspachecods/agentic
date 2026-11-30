import Foundation

/// The rules that take a started task's selected text out of its note. Pure: it reads and writes nothing.
/// Matching is literal and counts UTF-16 code units (`NSString`, `.literal`), never canonical equivalence, so a
/// composed "é" does not match a decomposed one.
public enum SelectionRemoval {
    /// What a started to-do does with the selection its draft holds in the note.
    public enum Outcome: Equatable {
        /// The selection leaves the note, where it still is or where it occurs once.
        case remove
        /// The owner turned the "Remove selected text from note" toggle off.
        case keptByChoice
        /// The toggle is on, but the description no longer holds the draft's text, so the text stays.
        case keptDescriptionChanged
    }

    /// The outcome of a start: the toggle's value decides first, and with it on the description must still hold the
    /// draft's text. With the toggle off the outcome is always `keptByChoice`.
    public static func outcome(removes: Bool, description: String, draftBody: String) -> Outcome {
        guard removes else { return .keptByChoice }
        return self.description(description, contains: draftBody) ? .remove : .keptDescriptionChanged
    }

    /// The text with the selection taken out, or nil when the selection cannot be found safely. The selection is
    /// removed where `range` still holds it; else where it occurs exactly once (overlapping occurrences count as
    /// several). Nothing else in the text changes. Nil for an empty selection, no occurrence or several.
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

    /// True when the text at `range` is exactly the selection. A range that is negative or past the end holds nothing.
    public static func holds(_ selected: String, at range: NSRange, in text: String) -> Bool {
        let source = text as NSString
        guard !selected.isEmpty, range.location >= 0, range.length == selected.utf16.count,
              NSMaxRange(range) <= source.length else { return false }
        return source.substring(with: range).utf16.elementsEqual(selected.utf16)
    }

    /// True when the started description still contains the draft's description literally. The task then holds the
    /// whole selection, so the selection may leave the note. An empty draft description counts as contained.
    public static func description(_ description: String, contains draftBody: String) -> Bool {
        draftBody.isEmpty || (description as NSString).range(of: draftBody, options: .literal).location != NSNotFound
    }

    /// Every literal occurrence of `selected` in `text`, overlapping ones included, in order.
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
