import CoreGraphics
import Foundation

public enum PanelPlacement {
    public static func topCenter(_ frame: CGRect) -> CGPoint {
        CGPoint(x: frame.midX, y: frame.maxY)
    }

    public static func isMoved(_ frame: CGRect, from anchor: CGPoint?) -> Bool {
        guard let anchor else { return false }
        let now = topCenter(frame)
        return abs(now.x - anchor.x) > 1 || abs(now.y - anchor.y) > 1
    }

    public static func isInHandle(_ point: CGPoint, of size: CGSize, height: CGFloat) -> Bool {
        point.x >= 0 && point.x <= size.width && point.y >= size.height - height && point.y <= size.height
    }

    public static func centered(_ size: CGSize, in area: CGRect) -> CGRect {
        CGRect(x: area.midX - size.width / 2, y: area.midY - size.height / 2, width: size.width, height: size.height)
    }

    public static func resized(_ frame: CGRect, to size: CGSize, in area: CGRect) -> CGRect {
        CGRect(x: frame.midX - size.width / 2, y: max(frame.maxY - size.height, area.minY),
               width: size.width, height: size.height)
    }
}
