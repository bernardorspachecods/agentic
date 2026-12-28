import Foundation

public struct SelectionCopy<Clipboard> {
    public struct Selection: Equatable {
        public let field: ObjectIdentifier
        public let range: NSRange
        public let text: String

        public init(field: ObjectIdentifier, range: NSRange, text: String) {
            self.field = field
            self.range = range
            self.text = text
        }
    }

    private struct Copied {
        let selection: Selection
        let changeCount: Int
        let replaced: Clipboard
    }

    private var last: Copied?

    public init() {}

    public static func copies(_ text: String) -> Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public mutating func record(
        _ selection: Selection, replaced: Clipboard, changeCountBefore: Int, changeCountAfter: Int
    ) {
        var kept = replaced
        if let last, last.changeCount == changeCountBefore, last.selection.field == selection.field,
           NSIntersectionRange(last.selection.range, selection.range) == last.selection.range {
            kept = last.replaced
        }
        last = Copied(selection: selection, changeCount: changeCountAfter, replaced: kept)
    }

    public mutating func restoreForPaste(over selection: Selection, changeCount: Int) -> Clipboard? {
        guard let last, last.changeCount == changeCount, last.selection == selection else { return nil }
        self.last = nil
        return last.replaced
    }
}
