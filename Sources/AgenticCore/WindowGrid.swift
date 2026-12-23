import Foundation

public struct WindowFrame: Equatable, Sendable {
    public let windowID: Int
    public let bounds: WindowBounds
    public let path: String

    public init(windowID: Int, bounds: WindowBounds, path: String = "") {
        self.windowID = windowID
        self.bounds = bounds
        self.path = path
    }
}

public struct WindowAssignment: Equatable, Sendable {
    public let windowID: Int
    public let bounds: WindowBounds
    public let floats: Bool

    public init(windowID: Int, bounds: WindowBounds, floats: Bool = false) {
        self.windowID = windowID
        self.bounds = bounds
        self.floats = floats
    }
}

public struct WindowGrid: Equatable, Sendable {
    public static let columnRange = 1...6
    public static let rowRange = 1...4
    public static let overlapRange = 0...200
    public static let `default` = WindowGrid(columns: 3, rows: 2, horizontalOverlap: 20, verticalOverlap: 20)

    public let columns: Int
    public let rows: Int
    public let horizontalOverlap: Int
    public let verticalOverlap: Int

    private init(columns: Int, rows: Int, horizontalOverlap: Int, verticalOverlap: Int) {
        self.columns = columns
        self.rows = rows
        self.horizontalOverlap = horizontalOverlap
        self.verticalOverlap = verticalOverlap
    }

    public static func resolved(columns: Int? = nil, rows: Int? = nil, horizontalOverlap: Int? = nil,
                                verticalOverlap: Int? = nil) -> WindowGrid {
        WindowGrid(
            columns: columns.map(clampColumns) ?? WindowGrid.default.columns,
            rows: rows.map(clampRows) ?? WindowGrid.default.rows,
            horizontalOverlap: horizontalOverlap.map(clampOverlap) ?? WindowGrid.default.horizontalOverlap,
            verticalOverlap: verticalOverlap.map(clampOverlap) ?? WindowGrid.default.verticalOverlap
        )
    }

    public static func clampColumns(_ value: Int) -> Int { clamp(value, columnRange) }
    public static func clampRows(_ value: Int) -> Int { clamp(value, rowRange) }
    public static func clampOverlap(_ value: Int) -> Int { clamp(value, overlapRange) }

    private static func clamp(_ value: Int, _ range: ClosedRange<Int>) -> Int {
        min(max(value, range.lowerBound), range.upperBound)
    }

    public func cells(in area: ScreenArea) -> [WindowBounds] {
        gridSpans(in: area).cells()
    }

    public func windowID(forNumber number: Int, among windows: [WindowFrame], in area: ScreenArea) -> Int? {
        guard (1...(columns * rows)).contains(number) else { return nil }
        let spans = gridSpans(in: area)
        return windows.first { frame in
            spans.slotIndex(of: frame.bounds, windowCount: windows.count) == number - 1
        }?.windowID
    }

    public func assign(windows: [WindowFrame], opening newIDs: Set<Int> = [], in area: ScreenArea) -> [WindowAssignment] {
        let spans = gridSpans(in: area)
        let slots = spans.slots(for: windows.count)
        func index(of frame: WindowFrame) -> Int {
            newIDs.contains(frame.windowID) ? slots.count : spans.slotIndex(of: frame.bounds, windowCount: windows.count)
        }
        let ordered = windows.sorted { lhs, rhs in
            let lhsIndex = index(of: lhs)
            let rhsIndex = index(of: rhs)
            return lhsIndex == rhsIndex ? lhs.windowID < rhs.windowID : lhsIndex < rhsIndex
        }
        return ordered.enumerated().map { index, frame in
            WindowAssignment(windowID: frame.windowID, bounds: slots[index], floats: index >= spans.cellCount)
        }
    }

    func gridSpans(in area: ScreenArea) -> GridSpans {
        GridSpans(
            columns: WindowGrid.spans(start: area.x, length: area.width, count: columns, overlap: horizontalOverlap),
            rows: WindowGrid.spans(start: area.y, length: area.height, count: rows, overlap: verticalOverlap)
        )
    }

    static func nearest(_ spans: [Span], toDoubledCenter center: Int) -> Int {
        spans.indices.min { lhs, rhs in
            abs(spans[lhs].start + spans[lhs].end - center) < abs(spans[rhs].start + spans[rhs].end - center)
        } ?? 0
    }

    private static func spans(start: Int, length: Int, count: Int, overlap: Int) -> [Span] {
        let cellLength = max((length + (count - 1) * overlap) / count, 1)
        let step = max(cellLength - overlap, 1)
        return (0..<count).map { index in
            let spanStart = start + index * step
            let spanEnd = index == count - 1 ? start + length : spanStart + cellLength
            return (spanStart, spanEnd)
        }
    }
}

typealias Span = (start: Int, end: Int)

struct GridSpans {
    let columns: [Span]
    let rows: [Span]

    func cells() -> [WindowBounds] {
        columns.indices.flatMap { column in
            rows.indices.map { row in cell(column: column, row: row) }
        }
    }

    func cell(column: Int, row: Int) -> WindowBounds {
        WindowBounds(left: columns[column].start, top: rows[row].start,
                     right: columns[column].end, bottom: rows[row].end)
    }

    func cellIndex(column: Int, row: Int) -> Int {
        column * rows.count + row
    }

    func slotIndex(of bounds: WindowBounds, windowCount: Int) -> Int {
        if let floating = floatingIndex(of: bounds, windowCount: windowCount) { return cellCount + floating }
        return cellIndex(column: WindowGrid.nearest(columns, toDoubledCenter: bounds.left + bounds.right),
                         row: WindowGrid.nearest(rows, toDoubledCenter: bounds.top + bounds.bottom))
    }
}
