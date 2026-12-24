import Foundation

public struct ScreenArea: Equatable, Sendable {
    public let x: Int
    public let y: Int
    public let width: Int
    public let height: Int

    private static let lineWindowsCannotReach = 1

    public init(x: Int, y: Int, width: Int, height: Int) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public static func fromAppKit(
        visibleFrame: (minX: Double, minY: Double, width: Double, height: Double),
        primaryScreenHeight: Double
    ) -> ScreenArea {
        let maxY = visibleFrame.minY + visibleFrame.height
        return ScreenArea(
            x: Int(visibleFrame.minX.rounded()),
            y: Int((primaryScreenHeight - maxY).rounded()),
            width: Int(visibleFrame.width.rounded()),
            height: Int(visibleFrame.height.rounded()) - lineWindowsCannotReach
        )
    }
}

public struct WindowBounds: Equatable, Sendable {
    public let left: Int
    public let top: Int
    public let right: Int
    public let bottom: Int

    public init(left: Int, top: Int, right: Int, bottom: Int) {
        self.left = left
        self.top = top
        self.right = right
        self.bottom = bottom
    }

    public var width: Int { right - left }
    public var height: Int { bottom - top }
}
