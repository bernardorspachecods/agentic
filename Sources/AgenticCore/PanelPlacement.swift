import CoreGraphics
import Foundation

/// A panel opens centered and stays centered as it resizes, until the owner moves it.
public enum PanelPlacement {
    public static func topCenter(_ frame: CGRect) -> CGPoint {
        CGPoint(x: frame.midX, y: frame.maxY)
    }

    /// `anchor` is the top center the panel was last centered at, or nil on a new opening.
    public static func isMoved(_ frame: CGRect, from anchor: CGPoint?) -> Bool {
        guard let anchor else { return false }
        let now = topCenter(frame)
        return abs(now.x - anchor.x) > 1 || abs(now.y - anchor.y) > 1
    }

    public static func centered(_ size: CGSize, in area: CGRect) -> CGRect {
        CGRect(x: area.midX - size.width / 2, y: area.midY - size.height / 2, width: size.width, height: size.height)
    }

    /// Resizes around the top center, raised if the bottom would leave `area`.
    public static func resized(_ frame: CGRect, to size: CGSize, in area: CGRect) -> CGRect {
        CGRect(x: frame.midX - size.width / 2, y: max(frame.maxY - size.height, area.minY),
               width: size.width, height: size.height)
    }
}
