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
        return spans.cellIndex(containing: point).map { spans.cells()[$0] }
    }

    public func dropAssignments(dragging windowID: Int, to point: (x: Int, y: Int), among windows: [WindowFrame],
                                in area: ScreenArea) -> [WindowAssignment] {
        let spans = gridSpans(in: area)
        guard let dragged = windows.first(where: { $0.windowID == windowID }),
              let target = spans.cellIndex(containing: point) else { return [] }
        func slot(of frame: WindowFrame) -> Int { spans.slotIndex(of: frame.bounds, windowCount: windows.count) }
        let destination = WindowAssignment(windowID: windowID, bounds: spans.cells()[target])
        let occupant = windows
            .filter { $0.windowID != windowID && slot(of: $0) == target }
            .min { $0.windowID < $1.windowID }
        let origin = slot(of: dragged)
        guard let occupant, origin != target else {
            return destination.bounds == dragged.bounds ? [] : [destination]
        }
        let displaced = WindowAssignment(
            windowID: occupant.windowID, bounds: dragged.bounds, floats: origin >= spans.cellCount
        )
        return [destination, displaced].sorted { $0.windowID < $1.windowID }
    }
}

extension GridSpans {
    func cellIndex(containing point: (x: Int, y: Int)) -> Int? {
        guard let column = GridSpans.nearestContaining(columns, point.x),
              let row = GridSpans.nearestContaining(rows, point.y) else { return nil }
        return cellIndex(column: column, row: row)
    }

    private static func nearestContaining(_ spans: [Span], _ value: Int) -> Int? {
        func distance(_ index: Int) -> Int { abs(spans[index].start + spans[index].end - 2 * value) }
        return spans.indices
            .filter { spans[$0].start <= value && value < spans[$0].end }
            .min { distance($0) < distance($1) }
    }
}
