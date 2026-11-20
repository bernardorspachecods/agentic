import Foundation

/// Where a dragged card can be released: one of the board's columns, or the trash zone. Pure: the window
/// reports each target's frame, and this decides which target a point is over.
public enum BoardDropTarget: Hashable, Sendable {
    case column(BoardColumnKind)
    case trash

    /// A rectangle in the board's coordinate space. The minimum edges are inside; the maximum edges are not.
    public struct Frame: Equatable, Sendable {
        public var x: Double
        public var y: Double
        public var width: Double
        public var height: Double

        public init(x: Double, y: Double, width: Double, height: Double) {
            self.x = x
            self.y = y
            self.width = width
            self.height = height
        }

        public func contains(x pointX: Double, y pointY: Double) -> Bool {
            pointX >= x && pointX < x + width && pointY >= y && pointY < y + height
        }
    }

    /// The target under the point (`x`, `y`), or nil when it is over none of `frames`. Where the trash zone and a
    /// column overlap, the trash zone wins, so a card released over it is offered deletion, never a column.
    public static func at(x: Double, y: Double, in frames: [(target: BoardDropTarget, frame: Frame)]) -> BoardDropTarget? {
        if let trash = frames.first(where: { $0.target == .trash && $0.frame.contains(x: x, y: y) }) {
            return trash.target
        }
        return frames.first(where: { $0.frame.contains(x: x, y: y) })?.target
    }
}
