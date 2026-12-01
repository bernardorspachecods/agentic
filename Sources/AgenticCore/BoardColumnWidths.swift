import Foundation

public enum BoardColumnSide: Sendable {
    case toDo
    case toMerge
}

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

    public static func clamp(_ value: Double) -> Double {
        min(max(value, widthRange.lowerBound), widthRange.upperBound)
    }

    public static func resolved(
        toDo: Double?,
        toMerge: Double?,
        resetToDo: Double? = nil,
        resetToMerge: Double? = nil
    ) -> BoardColumnWidths {
        BoardColumnWidths(toDo: stored(toDo, reset: resetToDo), toMerge: stored(toMerge, reset: resetToMerge))
    }

    public func applying(delta: Double, to side: BoardColumnSide) -> BoardColumnWidths {
        switch side {
        case .toDo:
            BoardColumnWidths(toDo: Self.clamp(toDo + delta), toMerge: toMerge)
        case .toMerge:
            BoardColumnWidths(toDo: toDo, toMerge: Self.clamp(toMerge - delta))
        }
    }

    private static func stored(_ dragged: Double?, reset: Double?) -> Double {
        if let dragged, dragged.isFinite { return clamp(dragged) }
        if let reset, reset.isFinite { return clamp(reset) }
        return defaultWidth
    }
}
