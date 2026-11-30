import Foundation
import AgenticCore

/// `SelectionRemoval`: the selection leaves the note where it still is, else where it occurs once; nothing else changes,
/// and every match is literal by UTF-16 code units.
func selectionRemovalChecks() -> [Outcome] {
    func same(_ actual: String?, _ expected: String?) -> Bool {
        switch (actual, expected) {
        case (nil, nil): true
        case let (a?, e?): a.utf16.elementsEqual(e.utf16)
        default: false
        }
    }
    func check(_ name: String, _ actual: String?, _ expected: String?) -> Outcome {
        expect(name, same(actual, expected), "got \(String(describing: actual)), expected \(String(describing: expected))")
    }
    func range(_ location: Int, _ length: Int) -> NSRange { NSRange(location: location, length: length) }
    return [
        check("selection removal: the text at its range is removed",
              SelectionRemoval.removing("beta", range: range(6, 4), from: "alpha beta gamma"), "alpha  gamma"),
        check("selection removal: a moved selection that occurs once is removed",
              SelectionRemoval.removing("beta", range: range(0, 4), from: "x beta y"), "x  y"),
        check("selection removal: a moved selection that occurs twice is kept",
              SelectionRemoval.removing("beta", range: range(5, 4), from: "beta and beta"), nil),
        check("selection removal: overlapping occurrences count as several",
              SelectionRemoval.removing("aa", range: range(2, 2), from: "aaa"), nil),
        check("selection removal: the range that holds the selection wins over overlapping ones",
              SelectionRemoval.removing("aa", range: range(0, 2), from: "aaa"), "a"),
        check("selection removal: a selection that is gone is kept",
              SelectionRemoval.removing("beta", range: range(0, 4), from: "alpha gamma"), nil),
        check("selection removal: the whole text is removed",
              SelectionRemoval.removing("alpha", range: range(0, 5), from: "alpha"), ""),
        check("selection removal: an empty selection removes nothing",
              SelectionRemoval.removing("", range: range(0, 0), from: "alpha"), nil),
        check("selection removal: a range past the end is not a match",
              SelectionRemoval.removing("beta", range: range(8, 4), from: "alpha beta"), "alpha "),
        check("selection removal: a range past the end with no other occurrence is kept",
              SelectionRemoval.removing("beta", range: range(20, 4), from: "alpha"), nil),
        check("selection removal: a negative range falls back to the one occurrence",
              SelectionRemoval.removing("beta", range: range(-1, 4), from: "beta"), ""),
        check("selection removal: an emoji is removed as its code units",
              SelectionRemoval.removing("🙂 hi", range: range(2, 5), from: "a 🙂 hi b"), "a  b"),
        check("selection removal: CRLF line breaks are removed exactly",
              SelectionRemoval.removing("one\r\ntwo", range: range(0, 8), from: "one\r\ntwo\r\nthree"), "\r\nthree"),
        check("selection removal: composed é does not match a decomposed one",
              SelectionRemoval.removing("caf\u{e9}", range: range(0, 4), from: "cafe\u{301} x"), nil),
        check("selection removal: decomposed é matches itself where it is",
              SelectionRemoval.removing("cafe\u{301}", range: range(0, 5), from: "cafe\u{301} x"), " x"),
        expect("selection removal: a range holds the selection only by code units",
               SelectionRemoval.holds("caf\u{e9}", at: range(0, 4), in: "cafe\u{301}") == false),
        expect("selection removal: the description keeps the draft's text",
               SelectionRemoval.description("Title\n\nfix the beta part", contains: "fix the beta part")),
        expect("selection removal: an edited description does not contain the draft's text",
               SelectionRemoval.description("fix the gamma part", contains: "fix the beta part") == false),
        expect("selection removal: the description match is literal",
               SelectionRemoval.description("caf\u{e9}", contains: "cafe\u{301}") == false),
        expect("selection removal: an empty draft description is contained",
               SelectionRemoval.description("anything", contains: "")),
        expect("selection removal: the toggle on and the description kept removes the selection",
               SelectionRemoval.outcome(removes: true, description: "fix the beta part", draftBody: "fix the beta part")
                   == .remove),
        expect("selection removal: the toggle on and the description edited keeps the selection",
               SelectionRemoval.outcome(removes: true, description: "fix the gamma part", draftBody: "fix the beta part")
                   == .keptDescriptionChanged),
        expect("selection removal: the toggle off keeps the selection even when the description holds it",
               SelectionRemoval.outcome(removes: false, description: "fix the beta part", draftBody: "fix the beta part")
                   == .keptByChoice),
        expect("selection removal: the toggle off with an edited description is kept by choice",
               SelectionRemoval.outcome(removes: false, description: "fix the gamma part", draftBody: "fix the beta part")
                   == .keptByChoice),
    ]
}
