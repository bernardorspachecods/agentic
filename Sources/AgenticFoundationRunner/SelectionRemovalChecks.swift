import Foundation
import AgenticCore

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
        check("selection removal: CRLF lines are removed with the break they leave",
              SelectionRemoval.removing("one\r\ntwo", range: range(0, 8), from: "one\r\ntwo\r\nthree"), "three"),
        check("selection removal: composed é does not match a decomposed one",
              SelectionRemoval.removing("caf\u{e9}", range: range(0, 4), from: "cafe\u{301} x"), nil),
        check("selection removal: decomposed é matches itself where it is",
              SelectionRemoval.removing("cafe\u{301}", range: range(0, 5), from: "cafe\u{301} x"), " x"),
        expect("selection removal: a range holds the selection only by code units",
               SelectionRemoval.holds("caf\u{e9}", at: range(0, 4), in: "cafe\u{301}") == false),
        check("selection removal: a whole line leaves no blank line",
              SelectionRemoval.removing("- [ ] b", range: range(8, 7), from: "- [ ] a\n- [ ] b\n- [ ] c"),
              "- [ ] a\n- [ ] c"),
        check("selection removal: the last line leaves no trailing blank line",
              SelectionRemoval.removing("- [ ] b", range: range(8, 7), from: "- [ ] a\n- [ ] b"), "- [ ] a"),
        check("selection removal: the first line leaves no leading blank line",
              SelectionRemoval.removing("a", range: range(0, 1), from: "a\nb"), "b"),
        check("selection removal: a line with its break goes with no blank line",
              SelectionRemoval.removing("b\n", range: range(2, 2), from: "a\nb\nc"), "a\nc"),
        check("selection removal: a blank line left with spaces goes too",
              SelectionRemoval.removing("b", range: range(4, 1), from: "a\n  b\nc"), "a\nc"),
        check("selection removal: a CRLF line leaves no blank line",
              SelectionRemoval.removing("b", range: range(3, 1), from: "a\r\nb\r\nc"), "a\r\nc"),
        check("selection removal: blank lines that were already there stay",
              SelectionRemoval.removing("b", range: range(3, 1), from: "a\n\nb\n\nc"), "a\n\n\nc"),
    ]
}
