import Foundation

/// The visible area of one screen, in the coordinates iTerm uses for window bounds: the origin is
/// the top-left corner of the main screen and y grows downward. A secondary screen can have
/// negative or large coordinates.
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

    /// Converts an AppKit visible frame (origin bottom-left, y up) to iTerm's coordinates:
    /// `x` is the frame's minX, `y` is the primary screen's height minus the frame's maxY.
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

/// Window bounds in iTerm's form: `left`, `top`, `right` and `bottom` in points.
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

/// Where a new iTerm window appears: iTerm's own choice, a fixed spot on the screen, or a custom
/// point measured from the screen's top-left corner. The geometry and the storage form are
/// defined here only.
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

    /// The distance from the screen's edges for the corner anchors, in points.
    public static let margin = 24
    /// The allowed range of each custom value, in points.
    public static let customRange = 0...20000
    /// The stored name of the custom placement.
    public static let customName = "custom"
    /// The default custom point: the screen's top-left corner.
    public static let customDefault = 0

    public static func clampCustom(_ value: Int) -> Int {
        min(max(value, customRange.lowerBound), customRange.upperBound)
    }

    /// The placement for stored values. Unknown or missing names give `.system`. A missing custom
    /// value is `customDefault`; every custom value is clamped to `customRange`. Never fails.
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

    /// The stored name: `system`, the anchor's name, or `custom`.
    public var storageValue: String {
        switch self {
        case .system: return "system"
        case .anchor(let anchor): return anchor.rawValue
        case .custom: return WindowPlacement.customName
        }
    }

    /// The bounds of a window of the given size on `area`, or nil for `.system` (iTerm decides).
    /// The result always lies inside `area`; a window larger than the area is aligned to the
    /// area's top-left corner.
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

    /// The start that keeps `size` inside `[areaStart, areaStart + areaSize]`. A size larger than
    /// the area gives `areaStart`.
    private static func fit(_ start: Int, size: Int, areaStart: Int, areaSize: Int) -> Int {
        let latest = areaStart + areaSize - size
        if latest < areaStart { return areaStart }
        return min(max(start, areaStart), latest)
    }
}
