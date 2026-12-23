import AgenticCore

func windowGridOrderChecks() -> [Outcome] {
    let area = ScreenArea(x: 0, y: 25, width: 1728, height: 1000)
    let grid = WindowGrid.default
    let cells = grid.cells(in: area)
    func frame(_ id: Int, _ bounds: WindowBounds) -> WindowFrame {
        WindowFrame(windowID: id, bounds: bounds)
    }
    func result(_ id: Int, _ bounds: WindowBounds) -> WindowAssignment {
        WindowAssignment(windowID: id, bounds: bounds)
    }
    let arranged = cells.enumerated().map { frame($0.offset + 1, $0.element) }
    let arrangedResult = grid.assign(windows: arranged, in: area)
    let shuffled = [60, 50, 40, 30, 20, 10].enumerated().map { frame($0.element, cells[$0.offset]) }
    let dragged = frame(9, WindowBounds(left: 30, top: 45, right: 619, bottom: 555))
    let outsideLeft = frame(5, WindowBounds(left: -900, top: 25, right: -800, bottom: 535))
    let outsideBottomRight = frame(1, WindowBounds(left: 1800, top: 1100, right: 1900, bottom: 1200))
    let stacked = grid.assign(windows: (1...6).map { frame($0, cells[0]) }, in: area).map { [$0.bounds.left, $0.bounds.top] }
    let three = [frame(21, cells[0]), frame(12, cells[1]), frame(30, cells[2])]
    let opensOnFirst = frame(5, cells[0])
    let full = arranged.map { frame($0.windowID + 10, $0.bounds) }
    return [
        expectEqual("window grid order: windows fill the left column top to bottom, then the next column",
                    stacked, [[0, 25], [0, 515], [569, 25], [569, 515], [1138, 25], [1138, 515]]),
        expectEqual("window grid order: a new window takes the next cell and the others keep theirs",
                    grid.assign(windows: [opensOnFirst] + three, opening: [5], in: area),
                    [result(21, cells[0]), result(12, cells[1]), result(30, cells[2]), result(5, cells[3])]),
        expectEqual("window grid order: two new windows follow the others in the order they opened",
                    grid.assign(windows: [frame(9, cells[0]), frame(8, cells[1])] + three, opening: [8, 9], in: area).map(\.windowID),
                    [21, 12, 30, 8, 9]),
        expectEqual("window grid order: a new window on a full grid floats and moves no other",
                    grid.assign(windows: [opensOnFirst] + full, opening: [5], in: area).filter { !$0.floats },
                    full.map { result($0.windowID, $0.bounds) }),
        expectEqual("window grid order: an arranged set keeps its cells",
                    arrangedResult, arranged.map { result($0.windowID, $0.bounds) }),
        expectEqual("window grid order: assigning twice is a no-op",
                    grid.assign(windows: arrangedResult.map { frame($0.windowID, $0.bounds) }, in: area), arrangedResult),
        expectEqual("window grid order: reversed ids keep their positions",
                    grid.assign(windows: shuffled, in: area),
                    [result(60, cells[0]), result(50, cells[1]), result(40, cells[2]),
                     result(30, cells[3]), result(20, cells[4]), result(10, cells[5])]),
        expectEqual("window grid order: a window dragged inside its cell keeps the cell",
                    grid.assign(windows: [dragged, frame(1, cells[1])], in: area),
                    [result(9, cells[0]), result(1, cells[1])]),
        expectEqual("window grid order: windows in the same cell are ordered by id",
                    grid.assign(windows: [frame(7, cells[0]), frame(3, cells[0])], in: area),
                    [result(3, cells[0]), result(7, cells[1])]),
        expectEqual("window grid order: a center left of the area counts as the first column",
                    grid.assign(windows: [frame(2, cells[2]), outsideLeft], in: area),
                    [result(5, cells[0]), result(2, cells[1])]),
        expectEqual("window grid order: a center below and right of the area counts as the last cell",
                    grid.assign(windows: [outsideBottomRight, frame(2, cells[3])], in: area),
                    [result(2, cells[0]), result(1, cells[1])]),
        expectEqual("window grid order: no windows gives no assignments", grid.assign(windows: [], in: area), []),
        expectEqual("window grid order: one window in a 1 by 1 grid takes the whole area",
                    WindowGrid.resolved(columns: 1, rows: 1)
                        .assign(windows: [frame(4, cells[3])], in: area).map(\.bounds),
                    [WindowBounds(left: 0, top: 25, right: 1728, bottom: 1025)]),
        expectEqual("window grid script: the lookup checks the tmuxWindowPane variable",
                    ITermWindowScripts.lookupWindows([1]).contains("tmuxWindowPane"), true),
        expectEqual("window grid parse: entries become frames with their bounds",
                    ITermWindowScripts.parseWindowFrames("3\t0\t25\t589\t535\n11\t-1896\t-74\t-1596\t126\n"),
                    [frame(3, WindowBounds(left: 0, top: 25, right: 589, bottom: 535)),
                     frame(11, WindowBounds(left: -1896, top: -74, right: -1596, bottom: 126))]),
        expectEqual("window grid parse: malformed entries are skipped",
                    ITermWindowScripts.parseWindowFrames("x\t1\t2\t3\t4\n5\t1\t2\n6\t1\t2\t3\t4\n"),
                    [frame(6, WindowBounds(left: 1, top: 2, right: 3, bottom: 4))]),
        expectEqual("window grid parse: empty text gives no frames", ITermWindowScripts.parseWindowFrames(""), []),
        expect("window grid script: the set script names each window id and its bounds",
               ITermWindowScripts.setBounds([result(42, WindowBounds(left: 120, top: 140, right: 690, bottom: 602)),
                                             result(7, cells[0])]).contains("whose id is 42") &&
               ITermWindowScripts.setBounds([result(42, WindowBounds(left: 120, top: 140, right: 690, bottom: 602))])
                   .contains("{120, 140, 690, 602}"),
               "the set script lacks an id or its bounds"),
        expectEqual("window grid script: one set script covers all windows in one tell block",
                    ITermWindowScripts.setBounds([result(42, cells[0]), result(7, cells[1])])
                        .components(separatedBy: "tell application").count - 1, 1),
        expectEqual("window grid raise: floating windows are raised top first, then left",
                    ITermWindowScripts.raiseOrder([
                        WindowAssignment(windowID: 5, bounds: WindowBounds(left: 0, top: 300, right: 10, bottom: 310), floats: true),
                        WindowAssignment(windowID: 9, bounds: WindowBounds(left: 50, top: 100, right: 60, bottom: 110), floats: true),
                        WindowAssignment(windowID: 2, bounds: WindowBounds(left: 0, top: 0, right: 10, bottom: 10)),
                        WindowAssignment(windowID: 4, bounds: WindowBounds(left: 10, top: 100, right: 20, bottom: 110), floats: true),
                    ]).map(\.windowID),
                    [4, 9, 5]),
        expect("window grid raise: the set script selects floating windows in the raise order",
               ITermWindowScripts.setBounds([
                   WindowAssignment(windowID: 5, bounds: cells[0], floats: true),
                   WindowAssignment(windowID: 9, bounds: cells[1], floats: true),
               ]).components(separatedBy: "select window id 9").count == 2
                   && ITermWindowScripts.setBounds([
                       WindowAssignment(windowID: 5, bounds: cells[0], floats: true),
                       WindowAssignment(windowID: 9, bounds: cells[1], floats: true),
                   ]).contains("select window id 9"),
               "the raise lines are missing"),
    ]
}
