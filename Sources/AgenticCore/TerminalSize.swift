import Foundation

/// The size of a terminal window in columns and rows. The limits and the default are defined
/// here only. The one initializer that takes raw values is private, so a value outside the limits
/// can never be built and never reaches tmux.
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

    /// The nearest limit for each value that is out of range. Never fails.
    public static func clamped(columns: Int, rows: Int) -> TerminalSize {
        TerminalSize(columns: clampColumns(columns), rows: clampRows(rows))
    }

    /// The size for stored values: a missing value (nil) gives that axis's default, and any other
    /// value is clamped. Never fails.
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
