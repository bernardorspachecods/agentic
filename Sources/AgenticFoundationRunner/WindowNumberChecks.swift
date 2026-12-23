import AgenticCore

func windowNumberChecks() -> [Outcome] {
    let area = ScreenArea(x: 0, y: 25, width: 1728, height: 1000)
    let cells = WindowGrid.default.cells(in: area)
    func frame(_ id: Int, _ bounds: WindowBounds) -> WindowFrame {
        WindowFrame(windowID: id, bounds: bounds)
    }
    func rowByRow(_ cells: [WindowBounds]) -> [WindowBounds] {
        cells.sorted { ($0.top, $0.left) < ($1.top, $1.left) }
    }
    let arranged = rowByRow(cells).enumerated().map { frame($0.offset + 1, $0.element) }
    func number(_ n: Int, _ windows: [WindowFrame], _ grid: WindowGrid = .default) -> Int? {
        grid.windowID(forNumber: n, among: windows, in: area)
    }
    let offCenter = frame(9, WindowBounds(left: 700, top: 600, right: 1000, bottom: 900))
    let sameCell = [frame(7, cells[0]), frame(3, cells[0])]
    let twoByTwo = WindowGrid.resolved(columns: 2, rows: 2)
    let twoByTwoCells = twoByTwo.cells(in: area)
    let twoByTwoWindows = rowByRow(twoByTwoCells).enumerated().map { frame($0.offset + 1, $0.element) }
    return [
        expectEqual("window number: 1 is the top-left window", number(1, arranged), 1),
        expectEqual("window number: 2 is the bottom-left window, not top-middle", number(2, arranged), 4),
        expectEqual("window number: 3 is the top-middle window", number(3, arranged), 2),
        expectEqual("window number: 4 is the bottom-middle window", number(4, arranged), 5),
        expectEqual("window number: 5 is the top-right window", number(5, arranged), 3),
        expectEqual("window number: 6 is the bottom-right window", number(6, arranged), 6),
        expectEqual("window number: an unarranged window off-center takes its nearest cell",
                    number(4, [offCenter]), 9),
        expectEqual("window number: the off-center window leaves the top-left cell empty",
                    number(1, [offCenter]), nil),
        expectEqual("window number: two windows in one cell give the first in input order",
                    number(1, sameCell), 7),
        expectEqual("window number: reversing the input picks the other window in a shared cell",
                    number(1, Array(sameCell.reversed())), 3),
        expectEqual("window number: an empty cell gives nil", number(2, [frame(1, cells[0])]), nil),
        expectEqual("window number: 0 gives nil", number(0, arranged), nil),
        expectEqual("window number: a negative number gives nil", number(-1, arranged), nil),
        expectEqual("window number: 7 is above the 6 cells of the default grid", number(7, arranged), nil),
        expectEqual("window number: no windows gives nil", number(1, []), nil),
        expectEqual("window number: a 2 by 2 grid numbers column by column",
                    (1...4).map { number($0, twoByTwoWindows, twoByTwo) },
                    [1, 3, 2, 4]),
        expectEqual("window number: a 2 by 2 grid has no number 5", number(5, twoByTwoWindows, twoByTwo), nil),
    ]
}
