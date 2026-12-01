import Foundation

public struct TerminalSize: Equatable, Sendable {
    public static let columnRange = 20...500
    public static let rowRange = 5...200
    public static let `default` = TerminalSize(columns: 140, rows: 40)

    public let columns: Int
    public let rows: Int

    private init(columns: Int, rows: Int) {
        self.columns = columns
        self.rows = rows
    }

    public static func clamped(columns: Int, rows: Int) -> TerminalSize {
        TerminalSize(columns: clampColumns(columns), rows: clampRows(rows))
    }

    public static func resolved(columns: Int?, rows: Int?) -> TerminalSize {
        TerminalSize(
            columns: columns.map(clampColumns) ?? TerminalSize.default.columns,
            rows: rows.map(clampRows) ?? TerminalSize.default.rows
        )
    }

    public static func clampColumns(_ value: Int) -> Int {
        min(max(value, columnRange.lowerBound), columnRange.upperBound)
    }

    public static func clampRows(_ value: Int) -> Int {
        min(max(value, rowRange.lowerBound), rowRange.upperBound)
    }
}
