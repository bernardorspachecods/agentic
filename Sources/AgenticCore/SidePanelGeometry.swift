import Foundation

/// Where the side panel sits on the screen. The panel keeps under the menu bar the same gap the Dock leaves below it.
public enum SidePanelGeometry {
    public struct Placement: Equatable, Sendable {
        public var x: Double
        public var y: Double
        public var height: Double

        public init(x: Double, y: Double, height: Double) {
            self.x = x
            self.y = y
            self.height = height
        }
    }

    /// The space the Dock takes at the bottom of the screen, which `visibleFrame` leaves out.
    public static func dockGap(screenMinY: Double, visibleMinY: Double) -> Double {
        max(0, visibleMinY - screenMinY)
    }

    public static func placement(width: Double, screenMinY: Double, visibleMinY: Double, visibleMaxX: Double,
                                 visibleHeight: Double) -> Placement {
        let gap = dockGap(screenMinY: screenMinY, visibleMinY: visibleMinY)
        return Placement(x: visibleMaxX - width, y: visibleMinY, height: max(0, visibleHeight - gap))
    }
}
