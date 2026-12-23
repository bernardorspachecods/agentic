import AgenticCore

func windowGridOverflowChecks() -> [Outcome] {
    let area = ScreenArea(x: 0, y: 0, width: 2000, height: 780)
    let grid = WindowGrid.resolved(horizontalOverlap: 0, verticalOverlap: 0)
    let cells = grid.cells(in: area)
    func stacked(_ count: Int) -> [WindowFrame] {
        (1...count).map { WindowFrame(windowID: $0, bounds: cells[0], path: "/r\($0)") }
    }
    func moved(_ result: [WindowAssignment]) -> [WindowFrame] {
        result.map { WindowFrame(windowID: $0.windowID, bounds: $0.bounds, path: "/r\($0.windowID)") }
    }
    func floating(_ count: Int) -> [[Int]] {
        grid.assign(windows: stacked(count), in: area).filter(\.floats).map { [$0.bounds.left, $0.bounds.top] }
    }
    let overlapping = WindowGrid.default
    let layouts = [7, 8, 9, 10, 11, 14].flatMap { count in
        [grid, overlapping].map { layout -> Bool in
            let first = layout.assign(windows: stacked(count), in: area)
            return layout.assign(windows: moved(first), in: area) == first
        }
    }
    let ten = grid.assign(windows: stacked(10), in: area)
    let afterClosing = grid.assign(windows: moved(ten).filter { $0.windowID != 2 }, in: area)
    let script = ITermWindowScripts.setBounds(Array(ten.reversed()))
    let raised = script.split(separator: "\n").filter { $0.contains("select window id") }
        .compactMap { $0.split(separator: " ").last.flatMap { Int($0) } }
    let numbered = (1...6).map { grid.windowID(forNumber: $0, among: Array(moved(ten).reversed()), in: area) }
    return [
        expectEqual("window overflow: two extras sit side by side on the column seams at mid height",
                    floating(8), [[333, 195], [999, 195]]),
        expectEqual("window overflow: four extras take two layers at a third and two thirds of the height",
                    floating(10), [[333, 65], [999, 65], [333, 325], [999, 325]]),
        expectEqual("window overflow: a fifth extra adds a third layer",
                    floating(11).map { $0[1] }, [0, 0, 195, 195, 390]),
        expectEqual("window overflow: extras keep the cell size",
                    ten.filter(\.floats).map { [$0.bounds.width, $0.bounds.height] },
                    Array(repeating: [cells[0].width, cells[0].height], count: 4)),
        expect("window overflow: arranging again moves nothing", layouts.allSatisfy { $0 }, "a layout changed: \(layouts)"),
        expectEqual("window overflow: a closed grid window is refilled and three extras stay floating",
                    [afterClosing.filter(\.floats).count, afterClosing.filter { !$0.floats }.count], [3, 6]),
        expectEqual("window overflow: the script raises extras top layer first", raised, [7, 8, 9, 10]),
        expectEqual("window overflow: numbers reach only grid windows, in the order they fill the grid", numbered, [1, 2, 3, 4, 5, 6]),
    ]
}
