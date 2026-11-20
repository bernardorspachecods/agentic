import Foundation
import AgenticCore

/// `SearchSelection.decide`: the single-match auto-select and the return on clear, one check per rule.
func noteSearchSelectionChecks() -> [Outcome] {
    typealias Rule = SearchSelection
    let a = NoteKey(repoID: "r", noteID: "a")
    let b = NoteKey(repoID: "r", noteID: "b")
    let c = NoteKey(repoID: "s", noteID: "c")

    func decide(matches: [NoteKey], blank: Bool = false, current: NoteKey?, auto: Bool = false,
                saved: Rule.Saved? = nil, savedExists: Bool = false) -> Rule.Decision {
        Rule.decide(matches: matches, queryIsBlank: blank, current: current, currentIsAuto: auto,
                    saved: saved, savedExists: savedExists)
    }

    // The first query change saves the selection, then selects the single match.
    let first = decide(matches: [a], current: b)
    var outcomes = [
        expectEqual("search select: the first change saves the selection it found",
                    first.saved, Rule.Saved(key: b)),
        expectEqual("search select: a single match is selected",
                    first.change, .select(a)),
        expect("search select: the selection a single match makes is marked auto", first.autoSelected),
        expectEqual("search select: with no note open the saved selection is nil",
                    decide(matches: [a], current: nil).saved, Rule.Saved(key: nil)),
    ]

    // Zero matches keep the selection and the saved state.
    let none = decide(matches: [], current: b, saved: Rule.Saved(key: b))
    outcomes += [
        expectEqual("search select: no match keeps the selection", none.change, .keep),
        expectEqual("search select: no match keeps the saved selection", none.saved, Rule.Saved(key: b)),
        expect("search select: no match keeps a hand-picked selection unmarked", !none.autoSelected),
    ]

    // Two matches select nothing.
    let two = decide(matches: [a, c], current: b, saved: Rule.Saved(key: b))
    outcomes += [
        expectEqual("search select: two matches do not auto-select", two.change, .keep),
        expect("search select: two matches leave the selection unmarked", !two.autoSelected),
    ]

    // A single match that is already selected is not marked: clearing will not move it.
    let already = decide(matches: [a], current: a, saved: Rule.Saved(key: b))
    outcomes += [
        expectEqual("search select: a single match already selected is kept", already.change, .keep),
        expect("search select: a single match already selected is not auto", !already.autoSelected),
    ]

    // Auto-selected stays marked while the match count holds at one, and while it drops to zero or rises to two.
    let stillOne = decide(matches: [a], current: a, auto: true, saved: Rule.Saved(key: b))
    outcomes += [
        expectEqual("search select: an auto-selected single match stays selected", stillOne.change, .keep),
        expect("search select: an auto-selected single match stays marked", stillOne.autoSelected),
    ]
    let risesToTwo = decide(matches: [a, c], current: a, auto: true, saved: Rule.Saved(key: b))
    outcomes += [
        expect("search select: two matches keep an auto selection marked",
               risesToTwo.change == .keep && risesToTwo.autoSelected),
    ]

    // A count going 2 -> 1 -> 0, then clearing: the saved note comes back.
    let twoStep = decide(matches: [a, c], current: b)
    let oneStep = decide(matches: [a], current: b, saved: twoStep.saved)
    let zeroStep = decide(matches: [], current: a, auto: oneStep.autoSelected, saved: oneStep.saved)
    let clearStep = decide(matches: [], blank: true, current: a, auto: zeroStep.autoSelected,
                           saved: zeroStep.saved, savedExists: true)
    outcomes += [
        expectEqual("search select: 2 matches keep the selection", twoStep.change, .keep),
        expectEqual("search select: 1 match selects it", oneStep.change, .select(a)),
        expect("search select: 1 match is marked auto", oneStep.autoSelected),
        expectEqual("search select: 0 matches keep the match selected", zeroStep.change, .keep),
        expect("search select: 0 matches keep the auto mark", zeroStep.autoSelected),
        expectEqual("search select: clearing returns to the saved note", clearStep.change, .select(b)),
        expect("search select: clearing ends the search", clearStep.saved == nil),
        expect("search select: clearing removes the auto mark", !clearStep.autoSelected),
    ]

    // Clearing with no auto-selected note, or with no search, changes nothing.
    outcomes += [
        expectEqual("search select: clearing with no search keeps the selection",
                    decide(matches: [], blank: true, current: a, auto: true, saved: nil).change, .keep),
        expectEqual("search select: clearing with no search ends nothing",
                    decide(matches: [], blank: true, current: a, saved: nil).saved, nil),
        expectEqual("search select: clearing with the note picked by hand keeps it",
                    decide(matches: [], blank: true, current: c, auto: false, saved: Rule.Saved(key: b), savedExists: true).change,
                    .keep),
        expect("search select: clearing with the note picked by hand ends the search",
               decide(matches: [], blank: true, current: c, saved: Rule.Saved(key: b), savedExists: true).saved == nil),
    ]

    // A note picked by hand during the search, then cleared: the note stays.
    let picked = decide(matches: [], blank: true, current: c, auto: false, saved: Rule.Saved(key: b), savedExists: true)
    outcomes.append(expectEqual("search select: a hand-picked note is kept on clear", picked.change, .keep))

    // A saved note that disappeared: clearing selects nothing.
    let gone = decide(matches: [], blank: true, current: a, auto: true, saved: Rule.Saved(key: b), savedExists: false)
    outcomes += [
        expectEqual("search select: a saved note that disappeared is not selected", gone.change, .select(nil)),
        expect("search select: a saved note that disappeared ends the search", gone.saved == nil),
    ]

    // With no note open when the search began, clearing deselects the auto-selected note.
    outcomes.append(expectEqual("search select: no note open before the search clears to nothing",
                                decide(matches: [], blank: true, current: a, auto: true,
                                       saved: Rule.Saved(key: nil)).change,
                                .select(nil)))

    // A single match replaces a note picked by hand, as the rule says.
    outcomes.append(expectEqual("search select: a single match replaces a hand-picked note",
                                decide(matches: [a], current: c, saved: Rule.Saved(key: b)).change, .select(a)))
    return outcomes
}
