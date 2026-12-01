import Foundation

public struct ScreenArea: Equatable, Sendable {
    public let x: Int
    public let y: Int
    public let width: Int
    public let height: Int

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
            height: Int(visibleFrame.height.rounded())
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

public enum WindowPlacement: Equatable, Sendable {
    case system
    case anchor(Anchor)
    case custom(x: Int, y: Int)

    public enum Anchor: String, CaseIterable, Sendable {
        case topLeft
        case topRight
        case center
        case bottomLeft
        case bottomRight
    }

    public static let margin = 24
    public static let customRange = 0...20000
    public static let customName = "custom"
    public static let customDefault = 0

    public static func clampCustom(_ value: Int) -> Int {
        min(max(value, customRange.lowerBound), customRange.upperBound)
    }

    public init(storage: String?, customX: Int?, customY: Int?) {
        if storage == WindowPlacement.customName {
            self = .custom(x: WindowPlacement.clampCustom(customX ?? WindowPlacement.customDefault),
                           y: WindowPlacement.clampCustom(customY ?? WindowPlacement.customDefault))
        } else if let storage, let anchor = Anchor(rawValue: storage) {
            self = .anchor(anchor)
        } else {
            self = .system
        }
    }

    public var storageValue: String {
        switch self {
        case .system: return "system"
        case .anchor(let anchor): return anchor.rawValue
        case .custom: return WindowPlacement.customName
        }
    }

    public func bounds(windowWidth: Int, windowHeight: Int, in area: ScreenArea) -> WindowBounds? {
        let origin: (x: Int, y: Int)
        switch self {
        case .system:
            return nil
        case .custom(let x, let y):
            origin = (area.x + x, area.y + y)
        case .anchor(let anchor):
            origin = WindowPlacement.anchorOrigin(anchor, windowWidth: windowWidth,
                                                  windowHeight: windowHeight, in: area)
        }
        let left = WindowPlacement.fit(origin.x, size: windowWidth, areaStart: area.x, areaSize: area.width)
        let top = WindowPlacement.fit(origin.y, size: windowHeight, areaStart: area.y, areaSize: area.height)
        return WindowBounds(left: left, top: top, right: left + windowWidth, bottom: top + windowHeight)
    }

    private static func anchorOrigin(_ anchor: Anchor, windowWidth: Int, windowHeight: Int,
                                     in area: ScreenArea) -> (x: Int, y: Int) {
        let right = area.x + area.width - margin - windowWidth
        let bottom = area.y + area.height - margin - windowHeight
        switch anchor {
        case .topLeft: return (area.x + margin, area.y + margin)
        case .topRight: return (right, area.y + margin)
        case .bottomLeft: return (area.x + margin, bottom)
        case .bottomRight: return (right, bottom)
        case .center: return (area.x + (area.width - windowWidth) / 2, area.y + (area.height - windowHeight) / 2)
        }
    }

    private static func fit(_ start: Int, size: Int, areaStart: Int, areaSize: Int) -> Int {
        let latest = areaStart + areaSize - size
        if latest < areaStart { return areaStart }
        return min(max(start, areaStart), latest)
    }
}
