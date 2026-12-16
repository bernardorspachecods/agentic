import AgenticCore

func windowChangesChecks() -> [Outcome] {
    let a = WindowBounds(left: 0, top: 0, right: 500, bottom: 400)
    let b = WindowBounds(left: 500, top: 0, right: 1000, bottom: 400)
    let moved = WindowBounds(left: 40, top: 30, right: 540, bottom: 430)

    func run(_ steps: [([Int: WindowBounds], Bool)]) -> [Bool] {
        var changes = WindowChanges()
        return steps.map { changes.closedOrMoved($0.0, mouseDown: $0.1) }
    }

    var reset = WindowChanges()
    _ = reset.closedOrMoved([1: a], mouseDown: false)
    reset.reset()

    return [
        expectEqual("window changes: a closed window is reported once it settles",
                    run([([1: a, 2: b], false), ([1: a], false), ([1: a], false), ([1: a], false)]),
                    [false, false, true, false]),
        expectEqual("window changes: a move waits for the mouse to be released",
                    run([([1: a], false), ([1: moved], true), ([1: moved], true), ([1: moved], false)]),
                    [false, false, false, true]),
        expectEqual("window changes: a new window alone is not reported",
                    run([([1: a], false), ([1: a, 2: b], false), ([1: a, 2: b], false)]),
                    [false, false, false]),
        expectEqual("window changes: a window moved back is not reported",
                    run([([1: a], false), ([1: moved], true), ([1: a], false), ([1: a], false)]),
                    [false, false, false, false]),
        expect("window changes: after a reset the current windows are the starting point",
               !reset.closedOrMoved([1: moved], mouseDown: false) && !reset.closedOrMoved([1: moved], mouseDown: false)),
    ]
}
