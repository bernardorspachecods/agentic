import Foundation

public enum BoardNavigation {
    public enum Direction: Sendable, CaseIterable {
        case up, down, left, right
    }

    public static func next(from selected: String?, direction: Direction, columns: [[String]]) -> String? {
        guard let (column, row) = position(of: selected, in: columns) else {
            return columns.first { !$0.isEmpty }?.first
        }
        switch direction {
        case .up:
            return row > 0 ? columns[column][row - 1] : nil
        case .down:
            return row + 1 < columns[column].count ? columns[column][row + 1] : nil
        case .left:
            return neighbor(of: column, row: row, step: -1, columns: columns)
        case .right:
            return neighbor(of: column, row: row, step: 1, columns: columns)
        }
    }

    private static func position(of id: String?, in columns: [[String]]) -> (column: Int, row: Int)? {
        guard let id else { return nil }
        for (column, ids) in columns.enumerated() {
            if let row = ids.firstIndex(of: id) { return (column, row) }
        }
        return nil
    }

    private static func neighbor(of column: Int, row: Int, step: Int, columns: [[String]]) -> String? {
        var index = column + step
        while columns.indices.contains(index) {
            let ids = columns[index]
            if !ids.isEmpty {
                return ids[min(row, ids.count - 1)]
            }
            index += step
        }
        return nil
    }
}
