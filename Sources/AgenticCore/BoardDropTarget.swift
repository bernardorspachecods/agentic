import Foundation

public enum BoardDropTarget: Hashable, Sendable {
    case column(BoardColumnKind)
    case trash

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

    public static func at(x: Double, y: Double, in frames: [(target: BoardDropTarget, frame: Frame)]) -> BoardDropTarget? {
        if let trash = frames.first(where: { $0.target == .trash && $0.frame.contains(x: x, y: y) }) {
            return trash.target
        }
        return frames.first(where: { $0.frame.contains(x: x, y: y) })?.target
    }
}
