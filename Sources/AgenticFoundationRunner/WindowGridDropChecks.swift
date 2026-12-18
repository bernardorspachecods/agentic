import AgenticCore

func windowGridDropChecks() -> [Outcome] {
    let area = ScreenArea(x: 0, y: 25, width: 1728, height: 1000)
    let grid = WindowGrid.default
    let cells = grid.cells(in: area)
    let apart = WindowGrid.resolved(groupByRepo: false)
    let fourByTwo = WindowGrid.resolved(columns: 4, rows: 2)
    let wide = fourByTwo.cells(in: area)
    let offset = WindowBounds(left: cells[0].left + 30, top: cells[0].top + 20,
                              right: cells[0].right + 30, bottom: cells[0].bottom + 20)
    let seven = grid.assign(windows: (1...7).map { WindowFrame(windowID: $0, bounds: cells[0]) }, in: area)
    let sevenFrames = seven.map { WindowFrame(windowID: $0.windowID, bounds: $0.bounds) }
    let floatingBounds = seven.first { $0.floats }?.bounds ?? cells[0]
    let sameState = [WindowFrame(windowID: 1, bounds: cells[0], path: "/Users/x/a"),
                     WindowFrame(windowID: 2, bounds: cells[1], path: "/Users/x/b"),
                     WindowFrame(windowID: 3, bounds: cells[2], path: "/Users/x/c"),
                     WindowFrame(windowID: 4, bounds: cells[3], path: "/Users/x/a"),
                     WindowFrame(windowID: 5, bounds: cells[4], path: "/Users/x/b"),
                     WindowFrame(windowID: 6, bounds: cells[5], path: "/Users/x/c")]
    return [
        expectEqual("window drop: a point outside the grid on the left or top gives nothing",
                    dropAt(grid, 1, (-15, -15), [WindowFrame(windowID: 1, bounds: cells[0])], area), []),
        expectEqual("window drop: a point past the grid's right edge gives nothing",
                    dropAt(grid, 1, (1728, 500), [WindowFrame(windowID: 1, bounds: cells[0])], area), []),
        expectEqual("window drop: a window that is not among the windows gives nothing",
                    dropAt(grid, 9, center(cells[5]), [WindowFrame(windowID: 1, bounds: cells[0])], area), []),
        expectEqual("window drop: a drop on an empty cell moves the window there",
                    dropAt(grid, 1, center(cells[5]), [WindowFrame(windowID: 1, bounds: cells[0])], area),
                    [WindowAssignment(windowID: 1, bounds: cells[5])]),
        expectEqual("window drop: a drop on an occupied cell swaps the two windows",
                    dropAt(apart, 1, center(cells[4]), [WindowFrame(windowID: 1, bounds: cells[0]),
                                                        WindowFrame(windowID: 2, bounds: cells[4])], area),
                    [WindowAssignment(windowID: 1, bounds: cells[4]), WindowAssignment(windowID: 2, bounds: cells[0])]),
        expectEqual("window drop: a drop on its own cell snaps the window back and moves nothing else",
                    dropAt(grid, 1, center(cells[0]), [WindowFrame(windowID: 1, bounds: offset),
                                                       WindowFrame(windowID: 2, bounds: cells[1])], area),
                    [WindowAssignment(windowID: 1, bounds: cells[0])]),
        expectEqual("window drop: a window already in its cell gives nothing",
                    dropAt(grid, 1, center(cells[0]), [WindowFrame(windowID: 1, bounds: cells[0])], area), []),
        expectEqual("window drop: a floating window dropped on a cell takes it, the occupant takes its floating place",
                    dropAt(apart, 7, center(cells[0]), sevenFrames, area),
                    [WindowAssignment(windowID: 1, bounds: floatingBounds, floats: true),
                     WindowAssignment(windowID: 7, bounds: cells[0])]),
        expectEqual("window drop: a floating window dropped on an empty cell just moves there",
                    dropAt(apart, 7, center(cells[5]),
                           Array(sevenFrames.prefix(5)) + [WindowFrame(windowID: 7, bounds: floatingBounds)], area),
                    [WindowAssignment(windowID: 7, bounds: cells[5])]),
        expectEqual("window drop: the same repository is a window swap",
                    dropAt(grid, 1, center(cells[1]), [WindowFrame(windowID: 1, bounds: cells[0], path: "/Users/x/a"),
                                                       WindowFrame(windowID: 2, bounds: cells[1], path: "/Users/x/a"),
                                                       WindowFrame(windowID: 3, bounds: cells[2], path: "/Users/x/b")], area),
                    [WindowAssignment(windowID: 1, bounds: cells[1]), WindowAssignment(windowID: 2, bounds: cells[0])]),
        expectEqual("window drop: grouping off is a window swap, even where the blocks could trade",
                    dropAt(apart, 1, center(cells[1]), Array(sameState.prefix(2))
                           + [WindowFrame(windowID: 4, bounds: cells[3], path: "/Users/x/a")], area),
                    [WindowAssignment(windowID: 1, bounds: cells[1]), WindowAssignment(windowID: 2, bounds: cells[0])]),
        expectEqual("window drop: three repositories in equal blocks trade the first two columns, both rows moving",
                    dropAt(grid, 1, center(cells[1]), sameState, area),
                    [WindowAssignment(windowID: 1, bounds: cells[1]), WindowAssignment(windowID: 2, bounds: cells[0]),
                     WindowAssignment(windowID: 4, bounds: cells[4]), WindowAssignment(windowID: 5, bounds: cells[3])]),
        expectEqual("window drop: an unequal block moves with its own rows and the other block turns around",
                    dropAt(fourByTwo, 1, center(wide[1]), [
                        WindowFrame(windowID: 1, bounds: wide[0], path: "/Users/x/a"),
                        WindowFrame(windowID: 2, bounds: wide[1], path: "/Users/x/b"),
                        WindowFrame(windowID: 5, bounds: wide[5], path: "/Users/x/b"),
                        WindowFrame(windowID: 6, bounds: wide[2], path: "/Users/x/b"),
                        WindowFrame(windowID: 7, bounds: wide[6], path: "/Users/x/b"),
                        WindowFrame(windowID: 3, bounds: wide[3], path: "/Users/x/c")], area),
                    [WindowAssignment(windowID: 1, bounds: wide[2]), WindowAssignment(windowID: 2, bounds: wide[0]),
                     WindowAssignment(windowID: 5, bounds: wide[4]), WindowAssignment(windowID: 6, bounds: wide[1]),
                     WindowAssignment(windowID: 7, bounds: wide[5])]),
        expectEqual("window drop: a block between the two swapped repositories shifts with them",
                    dropAt(fourByTwo, 1, center(wide[2]), [
                        WindowFrame(windowID: 1, bounds: wide[0], path: "/Users/x/a"),
                        WindowFrame(windowID: 3, bounds: wide[1], path: "/Users/x/c"),
                        WindowFrame(windowID: 2, bounds: wide[2], path: "/Users/x/b"),
                        WindowFrame(windowID: 6, bounds: wide[3], path: "/Users/x/b")], area),
                    [WindowAssignment(windowID: 1, bounds: wide[3]), WindowAssignment(windowID: 2, bounds: wide[0]),
                     WindowAssignment(windowID: 3, bounds: wide[2]), WindowAssignment(windowID: 6, bounds: wide[1])]),
        expectEqual("window drop: a mixed column falls back to a window swap",
                    dropAt(grid, 1, center(cells[1]), [WindowFrame(windowID: 4, bounds: cells[3], path: "/Users/x/b"),
                                                       WindowFrame(windowID: 1, bounds: cells[0], path: "/Users/x/a"),
                                                       WindowFrame(windowID: 2, bounds: cells[1], path: "/Users/x/b")], area),
                    [WindowAssignment(windowID: 1, bounds: cells[1]), WindowAssignment(windowID: 2, bounds: cells[0])]),
        expectEqual("window drop: the same drop computed again gives the same result",
                    dropAt(grid, 1, center(cells[1]), sameState, area),
                    dropAt(grid, 1, center(cells[1]), sameState, area)),
        expectEqual("window drop: the order of the windows does not change the result",
                    dropAt(grid, 1, center(cells[1]), sameState.reversed(), area),
                    dropAt(grid, 1, center(cells[1]), sameState, area)),
        expectEqual("window drop: a point inside an overlap goes to the nearer cell",
                    [grid.cell(at: (575, 100), in: area), grid.cell(at: (580, 100), in: area)],
                    [Optional(cells[0]), Optional(cells[1])]),
        expectEqual("window drop: a point below the grid gives no cell",
                    grid.cell(at: (1000, 1100), in: area), nil),
        expectEqual("window drop: a window moved by its title bar is found by its origin",
                    GridDrag.movedWindow(before: [4: cells[0], 5: cells[1]],
                                         now: [4: WindowBounds(left: 40, top: 60, right: 629, bottom: 570),
                                               5: cells[1]]), 4),
        expectEqual("window drop: a resize alone is not a drag",
                    GridDrag.movedWindow(before: [4: cells[0]],
                                         now: [4: WindowBounds(left: 0, top: 25, right: 700, bottom: 535)]), nil),
        expectEqual("window drop: a window that did not change is not a drag",
                    GridDrag.movedWindow(before: [4: cells[0]], now: [4: cells[0]]), nil),
        expectEqual("window drop: a window that closed during the drag is not a drag",
                    GridDrag.movedWindow(before: [4: cells[0]], now: [:]), nil),
        expectEqual("window drop: a move that also resizes is not a drag",
                    GridDrag.movedWindow(before: [4: cells[0]],
                                         now: [4: WindowBounds(left: 40, top: 60, right: 700, bottom: 570)]), nil),
    ]
}

private func center(_ bounds: WindowBounds) -> (x: Int, y: Int) {
    ((bounds.left + bounds.right) / 2, (bounds.top + bounds.bottom) / 2)
}

private func dropAt(_ grid: WindowGrid, _ id: Int, _ point: (x: Int, y: Int), _ windows: [WindowFrame],
                    _ area: ScreenArea) -> [WindowAssignment] {
    grid.dropAssignments(dragging: id, to: point, among: windows, in: area, repoFolders: [])
}
