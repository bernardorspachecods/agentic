import Foundation

public enum GridDrag {
    public static func movedWindow(before: [Int: WindowBounds], now: [Int: WindowBounds]) -> Int? {
        before.keys.sorted().first { id in
            guard let start = before[id], let current = now[id] else { return false }
            return current.width == start.width && current.height == start.height
                && (current.left != start.left || current.top != start.top)
        }
    }
}

extension WindowGrid {
    public func cell(at point: (x: Int, y: Int), in area: ScreenArea) -> WindowBounds? {
        let spans = gridSpans(in: area)
        guard let position = spans.containingPosition(of: point) else { return nil }
        return spans.cell(column: position.column, row: position.row)
    }

    public func dropAssignments(dragging windowID: Int, to point: (x: Int, y: Int), among windows: [WindowFrame],
                                in area: ScreenArea, repoFolders: [String]) -> [WindowAssignment] {
        let spans = gridSpans(in: area)
        guard let dragged = windows.first(where: { $0.windowID == windowID }),
              let target = spans.containingPosition(of: point) else { return [] }
        return GridDrop(grid: self, spans: spans, windows: windows, dragged: dragged,
                        target: target, repoFolders: repoFolders).assignments()
    }
}

struct CellPosition: Equatable {
    let column: Int
    let row: Int
}

extension GridSpans {
    func cellPosition(of bounds: WindowBounds, windowCount: Int) -> CellPosition? {
        guard floatingIndex(of: bounds, windowCount: windowCount) == nil else { return nil }
        let position = position(of: bounds)
        return CellPosition(column: position.column, row: position.row)
    }

    func cell(column: Int, row: Int) -> WindowBounds {
        WindowBounds(left: columns[column].start, top: rows[row].start,
                     right: columns[column].end, bottom: rows[row].end)
    }

    func containingPosition(of point: (x: Int, y: Int)) -> CellPosition? {
        guard let column = GridSpans.nearestContaining(columns, point.x),
              let row = GridSpans.nearestContaining(rows, point.y) else { return nil }
        return CellPosition(column: column, row: row)
    }

    private static func nearestContaining(_ spans: [Span], _ value: Int) -> Int? {
        func distance(_ index: Int) -> Int { abs(spans[index].start + spans[index].end - 2 * value) }
        return spans.indices
            .filter { spans[$0].start <= value && value < spans[$0].end }
            .min { distance($0) < distance($1) }
    }
}

struct GridDrop {
    let grid: WindowGrid
    let spans: GridSpans
    let windows: [WindowFrame]
    let dragged: WindowFrame
    let target: CellPosition
    let repoFolders: [String]

    func assignments() -> [WindowAssignment] {
        let moves = cellPosition(of: dragged) == target
            ? [WindowAssignment(windowID: dragged.windowID, bounds: spans.cell(column: target.column, row: target.row))]
            : repositorySwap() ?? windowSwap()
        let before = Dictionary(windows.map { ($0.windowID, $0.bounds) }, uniquingKeysWith: { first, _ in first })
        return moves.filter { $0.bounds != before[$0.windowID] }.sorted { $0.windowID < $1.windowID }
    }

    private func windowSwap() -> [WindowAssignment] {
        let destination = WindowAssignment(
            windowID: dragged.windowID, bounds: spans.cell(column: target.column, row: target.row)
        )
        guard let occupant = occupant() else { return [destination] }
        return [destination, WindowAssignment(
            windowID: occupant.windowID, bounds: dragged.bounds, floats: isFloating(dragged.bounds)
        )]
    }

    private func repositorySwap() -> [WindowAssignment]? {
        guard grid.groupByRepo, cellPosition(of: dragged) != nil,
              let occupant = occupant(), key(of: dragged) != key(of: occupant),
              let blocks = columnBlocks(),
              let mine = blocks[key(of: dragged)], let theirs = blocks[key(of: occupant)] else { return nil }
        let swap = mine.lowerBound < theirs.lowerBound
            ? BlockSwap(first: mine, second: theirs)
            : BlockSwap(first: theirs, second: mine)
        return windows.compactMap { frame in
            guard let position = cellPosition(of: frame) else { return nil }
            let column = swap.column(after: position.column)
            guard column != position.column else { return nil }
            return WindowAssignment(windowID: frame.windowID, bounds: spans.cell(column: column, row: position.row))
        }
    }

    private func columnBlocks() -> [String: Range<Int>]? {
        var keyByColumn: [Int: String] = [:]
        for frame in windows {
            guard let position = cellPosition(of: frame) else { continue }
            let key = key(of: frame)
            if let known = keyByColumn[position.column], known != key { return nil }
            keyByColumn[position.column] = key
        }
        var columnsByKey: [String: [Int]] = [:]
        for (column, key) in keyByColumn {
            columnsByKey[key, default: []].append(column)
        }
        var blocks: [String: Range<Int>] = [:]
        for (key, columns) in columnsByKey {
            guard let low = columns.min(), let high = columns.max(), columns.count == high - low + 1 else {
                return nil
            }
            blocks[key] = low..<high + 1
        }
        return blocks
    }

    private func occupant() -> WindowFrame? {
        windows
            .filter { $0.windowID != dragged.windowID && cellPosition(of: $0) == target }
            .min { $0.windowID < $1.windowID }
    }

    private func cellPosition(of frame: WindowFrame) -> CellPosition? {
        spans.cellPosition(of: frame.bounds, windowCount: windows.count)
    }

    private func isFloating(_ bounds: WindowBounds) -> Bool {
        spans.floatingIndex(of: bounds, windowCount: windows.count) != nil
    }

    private func key(of frame: WindowFrame) -> String {
        GroupedLayout.groupKey(for: frame, folders: repoFolders)
    }
}

struct BlockSwap {
    let first: Range<Int>
    let second: Range<Int>

    private var middle: Range<Int> { first.upperBound..<second.lowerBound }

    func column(after column: Int) -> Int {
        if first.contains(column) { return column + second.count + middle.count }
        if middle.contains(column) { return column - middle.lowerBound + first.lowerBound + second.count }
        if second.contains(column) { return column - second.lowerBound + first.lowerBound }
        return column
    }
}
