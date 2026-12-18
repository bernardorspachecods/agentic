import Foundation

public struct ScreenReading: Equatable, Sendable {
    public let areas: [ScreenArea]
    public let pointer: ScreenArea?

    public init(areas: [ScreenArea], pointer: ScreenArea?) {
        self.areas = areas
        self.pointer = pointer
    }
}

public enum ScreenChoice: Equatable, Sendable {
    case pointer
    case mostWindows

    public func area(for windows: [WindowFrame], in screens: ScreenReading) -> ScreenArea? {
        switch self {
        case .pointer:
            return screens.pointer
        case .mostWindows:
            return screens.areas.max { lhs, rhs in
                Self.count(windows, in: lhs) < Self.count(windows, in: rhs)
            }
        }
    }

    private static func count(_ windows: [WindowFrame], in area: ScreenArea) -> Int {
        windows.count { window in
            let x = (window.bounds.left + window.bounds.right) / 2
            let y = (window.bounds.top + window.bounds.bottom) / 2
            return (area.x..<area.x + area.width).contains(x) && (area.y..<area.y + area.height).contains(y)
        }
    }
}
