import AgenticCore
import Foundation

func caretRevealChecks() -> [Outcome] {
    func offset(_ selection: (Int, Int), after previous: (Int, Int)) -> Int? {
        CaretReveal.offset(selection: NSRange(location: selection.0, length: selection.1),
                           previous: NSRange(location: previous.0, length: previous.1))
    }
    return [
        expectEqual("a moved caret is revealed", offset((40, 0), after: (10, 0)), 40),
        expectEqual("extending down reveals the end", offset((10, 30), after: (10, 0)), 40),
        expectEqual("extending up reveals the start", offset((4, 6), after: (10, 0)), 4),
        expectEqual("shrinking from below reveals the end", offset((10, 5), after: (10, 30)), 15),
        expectEqual("crossing the anchor upwards reveals the start", offset((2, 8), after: (10, 5)), 2),
        expectEqual("selecting everything keeps the view still", offset((0, 100), after: (40, 0)), nil)
    ]
}
