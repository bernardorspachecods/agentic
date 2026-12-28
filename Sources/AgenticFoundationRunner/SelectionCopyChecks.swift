import AgenticCore
import Foundation

private final class Field {}

func selectionCopyChecks() -> [Outcome] {
    let field = Field()
    let other = Field()
    func selection(_ location: Int, _ length: Int, in owner: Field) -> SelectionCopy<String>.Selection {
        .init(field: ObjectIdentifier(owner), range: NSRange(location: location, length: length), text: "\(location)-\(length)")
    }
    func copied(_ steps: [(SelectionCopy<String>.Selection, String, Int)]) -> SelectionCopy<String> {
        var copy = SelectionCopy<String>()
        for (chosen, replaced, before) in steps {
            copy.record(chosen, replaced: replaced, changeCountBefore: before, changeCountAfter: before + 1)
        }
        return copy
    }

    let word = selection(4, 3, in: field)
    let line = selection(0, 12, in: field)

    var over = copied([(word, "url", 1)])
    var elsewhere = copied([(word, "url", 1)])
    var otherField = copied([(word, "url", 1)])
    var newerClipboard = copied([(word, "url", 1)])
    var grown = copied([(word, "url", 1), (line, "word", 2)])
    var apart = copied([(word, "url", 1), (selection(20, 2, in: field), "word", 2)])
    var interrupted = copied([(word, "url", 1), (line, "explicit", 5)])

    return [
        expect("a blank selection is not copied", !SelectionCopy<String>.copies(" \n\t ") && SelectionCopy<String>.copies(" a ")),
        expect("pasting over the copied selection gets the replaced clipboard back",
              over.restoreForPaste(over: word, changeCount: 2) == "url"),
        expect("the replaced clipboard comes back once", over.restoreForPaste(over: word, changeCount: 2) == nil),
        expect("pasting over another selection pastes what was copied",
              elsewhere.restoreForPaste(over: selection(8, 3, in: field), changeCount: 2) == nil),
        expect("the same range in another field is not the copied selection",
              otherField.restoreForPaste(over: selection(4, 3, in: other), changeCount: 2) == nil),
        expect("a later copy from anywhere wins", newerClipboard.restoreForPaste(over: word, changeCount: 3) == nil),
        expect("growing a selection keeps the first replaced clipboard",
              grown.restoreForPaste(over: line, changeCount: 3) == "url"),
        expect("a separate selection replaces the clipboard the last one wrote",
              apart.restoreForPaste(over: selection(20, 2, in: field), changeCount: 3) == "word"),
        expect("growing after another copy keeps that copy",
              interrupted.restoreForPaste(over: line, changeCount: 6) == "explicit")
    ]
}
