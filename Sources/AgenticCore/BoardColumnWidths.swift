import Foundation

/// The side column of the board whose boundary with Working is dragged: To-do or To be merged.
public enum BoardColumnSide: Sendable {
    case toDo
    case toMerge
}

/// The widths of the board's two side columns, To-do and To be merged, in points. Working takes the rest
/// of the row. The default, the range and the clamping are defined here only.
public struct BoardColumnWidths: Equatable, Sendable {
    public static let defaultWidth: Double = 150
    public static let widthRange: ClosedRange<Double> = 120...600
    public static let `default` = BoardColumnWidths(toDo: defaultWidth, toMerge: defaultWidth)

    public let toDo: Double
    public let toMerge: Double

    private init(toDo: Double, toMerge: Double) {
        self.toDo = toDo
        self.toMerge = toMerge
    }

    public func width(of side: BoardColumnSide) -> Double {
        switch side {
        case .toDo: toDo
        case .toMerge: toMerge
        }
    }

    /// The nearest limit for a width that is out of range. Never fails.
    public static func clamp(_ value: Double) -> Double {
        min(max(value, widthRange.lowerBound), widthRange.upperBound)
    }

    /// The widths for stored values: a missing or non-finite value gives the default, and any other value
    /// is clamped. Never fails.
    public static func resolved(toDo: Double?, toMerge: Double?) -> BoardColumnWidths {
        BoardColumnWidths(toDo: stored(toDo), toMerge: stored(toMerge))
    }

    /// The widths after a drag of the boundary of `side` by `delta` points to the right. A positive delta
    /// widens To-do; the same drag to the left widens To be merged, so To be merged takes the opposite sign.
    /// Each width is clamped.
    public func applying(delta: Double, to side: BoardColumnSide) -> BoardColumnWidths {
        switch side {
        case .toDo:
            BoardColumnWidths(toDo: Self.clamp(toDo + delta), toMerge: toMerge)
        case .toMerge:
            BoardColumnWidths(toDo: toDo, toMerge: Self.clamp(toMerge - delta))
        }
    }

    private static func stored(_ value: Double?) -> Double {
        guard let value, value.isFinite else { return defaultWidth }
        return clamp(value)
    }
}
