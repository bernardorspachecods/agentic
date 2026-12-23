import AgenticCore

func windowGridChecks() -> [Outcome] {
    windowGridGeometryChecks() + windowGridOrderChecks() + windowGridRepoChecks() + windowNumberChecks() + windowGridOverflowChecks() + windowGridDropChecks()
}

func windowGridGeometryChecks() -> [Outcome] {
    let area = ScreenArea(x: 0, y: 25, width: 1728, height: 1000)
    func grid(columns: Int? = nil, rows: Int? = nil, horizontalOverlap: Int? = nil,
              verticalOverlap: Int? = nil) -> WindowGrid {
        WindowGrid.resolved(columns: columns, rows: rows, horizontalOverlap: horizontalOverlap,
                            verticalOverlap: verticalOverlap)
    }
    let defaultCells = WindowGrid.default.cells(in: area)
    let expectedDefault = [
        WindowBounds(left: 0, top: 25, right: 589, bottom: 535),
        WindowBounds(left: 0, top: 515, right: 589, bottom: 1025),
        WindowBounds(left: 569, top: 25, right: 1158, bottom: 535),
        WindowBounds(left: 569, top: 515, right: 1158, bottom: 1025),
        WindowBounds(left: 1138, top: 25, right: 1728, bottom: 535),
        WindowBounds(left: 1138, top: 515, right: 1728, bottom: 1025),
    ]
    var outcomes: [Outcome] = [
        expectEqual("window grid: default is 3 columns, 2 rows, 20 overlap",
                    [WindowGrid.default.columns, WindowGrid.default.rows, WindowGrid.default.horizontalOverlap,
                     WindowGrid.default.verticalOverlap], [3, 2, 20, 20]),
        expectEqual("window grid: default cells on the sample area, down each column from the left", defaultCells, expectedDefault),
        expectEqual("window grid: first cell starts at the area's top-left corner",
                    [defaultCells.first?.left, defaultCells.first?.top], [0, 25]),
        expectEqual("window grid: last cell ends at the area's bottom-right corner",
                    [defaultCells.last?.right, defaultCells.last?.bottom], [1728, 1025]),
        expectEqual("window grid: horizontal neighbors overlap by the overlap value",
                    defaultCells[0].right - defaultCells[2].left, 20),
        expectEqual("window grid: vertical neighbors overlap by the overlap value",
                    defaultCells[0].bottom - defaultCells[1].top, 20),
        expect("window grid: every cell lies inside the area",
               defaultCells.allSatisfy { $0.left >= area.x && $0.top >= area.y
                   && $0.right <= area.x + area.width && $0.bottom <= area.y + area.height },
               "a cell leaves the area"),
        expectEqual("window grid: no overlap gives adjacent cells",
                    grid(horizontalOverlap: 0, verticalOverlap: 0).cells(in: ScreenArea(x: 0, y: 0, width: 900, height: 600))[2].left, 300),
        expectEqual("window grid: 1 by 1 fills the whole area",
                    grid(columns: 1, rows: 1).cells(in: area),
                    [WindowBounds(left: 0, top: 25, right: 1728, bottom: 1025)]),
    ]
    outcomes += [
        expectEqual("window grid: columns below 1 go to 1", WindowGrid.clampColumns(0), 1),
        expectEqual("window grid: columns above 6 go to 6", WindowGrid.clampColumns(99), 6),
        expectEqual("window grid: rows below 1 go to 1", WindowGrid.clampRows(-3), 1),
        expectEqual("window grid: rows above 4 go to 4", WindowGrid.clampRows(9), 4),
        expectEqual("window grid: overlap below 0 goes to 0", WindowGrid.clampOverlap(-5), 0),
        expectEqual("window grid: overlap above 200 goes to 200", WindowGrid.clampOverlap(500), 200),
        expectEqual("window grid: nothing stored is the default", grid(), WindowGrid.default),
        expectEqual("window grid: out-of-range stored values are clamped",
                    grid(columns: 99, rows: 0, horizontalOverlap: -1, verticalOverlap: 999),
                    WindowGrid.resolved(columns: 6, rows: 1, horizontalOverlap: 0, verticalOverlap: 200)),
        expectEqual("window grid: a missing axis keeps its default while the others are stored",
                    grid(columns: 4).rows, WindowGrid.default.rows),
    ]
    return outcomes
}
