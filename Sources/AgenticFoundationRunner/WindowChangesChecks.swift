import AgenticCore

func windowChangesChecks() -> [Outcome] {
    let a = WindowBounds(left: 0, top: 0, right: 500, bottom: 400)
    let b = WindowBounds(left: 500, top: 0, right: 1000, bottom: 400)
    let moved = WindowBounds(left: 40, top: 30, right: 540, bottom: 430)

    func run(_ steps: [([Int: WindowBounds], Bool)]) -> [Set<WindowChange>] {
        var changes = WindowChanges()
        return steps.map { changes.observe($0.0, mouseDown: $0.1) }
    }

    func suspendedRun(swapped: Bool) -> [Set<WindowChange>] {
        var changes = WindowChanges()
        var out: [Set<WindowChange>] = []
        out.append(changes.observe([1: a], mouseDown: false))
        changes.pauseForDrag()
        out.append(changes.observe([1: moved], mouseDown: true))
        out.append(changes.observe([1: moved], mouseDown: false))
        changes.endDrag(swappedInGrid: swapped)
        out.append(changes.observe([1: moved], mouseDown: false))
        return out
    }

    var reset = WindowChanges()
    _ = reset.observe([1: a], mouseDown: false)
    reset.reset()

    return [
        expectEqual("window changes: a closed window is reported once it settles",
                    run([([1: a, 2: b], false), ([1: a], false), ([1: a], false), ([1: a], false)]),
                    [[], [], [.closed], []]),
        expectEqual("window changes: a move waits for the mouse to be released",
                    run([([1: a], false), ([1: moved], true), ([1: moved], true), ([1: moved], false)]),
                    [[], [], [], [.moved]]),
        expectEqual("window changes: a new window alone is not reported",
                    run([([1: a], false), ([1: a, 2: b], false), ([1: a, 2: b], false)]),
                    [[], [], []]),
        expectEqual("window changes: a window moved back is not reported",
                    run([([1: a], false), ([1: moved], true), ([1: a], false), ([1: a], false)]),
                    [[], [], [], []]),
        expect("window changes: after a reset the current windows are the starting point",
               reset.observe([1: moved], mouseDown: false).isEmpty && reset.observe([1: moved], mouseDown: false).isEmpty),
        expectEqual("window changes: a drag that a grid swap handles is not reported as a move",
                    suspendedRun(swapped: true),
                    [[], [], [], []]),
        expectEqual("window changes: a drag ending outside the grid is still reported as a move",
                    suspendedRun(swapped: false),
                    [[], [], [], [.moved]]),
        expectEqual("window changes: a close and a move in the same step are both reported",
                    run([([1: a, 2: b], false), ([1: moved], false), ([1: moved], false)]),
                    [[], [], [.closed, .moved]]),
    ]
}
