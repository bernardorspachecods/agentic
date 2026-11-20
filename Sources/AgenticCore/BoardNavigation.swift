import Foundation

/// The arrow-key walk over the board's cards. `columns` holds the ids of the cards each column shows, in
/// display order: columns left to right, cards top to bottom. Pure rule; the view maps a key to a direction
/// and scrolls to the card the rule returns.
public enum BoardNavigation {
    public enum Direction: Sendable, CaseIterable {
        case up, down, left, right
    }

    /// The card the selection moves to, or nil when it stays where it is.
    ///
    /// - Up and Down move within the column and stop at its ends.
    /// - Left and Right move to the nearest column that has cards, skipping empty ones, and stop at the first
    ///   or last column. The card kept is the one at the same index, or the last card of a shorter column.
    /// - With no selection, or a selected id that no column shows, every direction selects the first card of
    ///   the first column that has cards. Nil when no column has cards.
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

    /// The column and row of the card with `id`; nil for no id or an id no column shows.
    private static func position(of id: String?, in columns: [[String]]) -> (column: Int, row: Int)? {
        guard let id else { return nil }
        for (column, ids) in columns.enumerated() {
            if let row = ids.firstIndex(of: id) { return (column, row) }
        }
        return nil
    }

    /// The card at `row`, or the last card when the nearest non-empty column in `step` direction is shorter.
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
