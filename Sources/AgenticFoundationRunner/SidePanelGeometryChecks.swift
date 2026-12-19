import Foundation
import AgenticCore

func sidePanelGeometryChecks() -> [Outcome] {
    // A 3440 x 1440 screen, Dock at the bottom (81 pt), menu bar at the top (31 pt).
    let withDock = SidePanelGeometry.placement(width: 380, screenMinY: 0, visibleMinY: 81, visibleMaxX: 3440,
                                               visibleHeight: 1328)
    let topGap = (81 + 1328) - (withDock.y + withDock.height)
    let bottomGap = withDock.y - 0
    let noDock = SidePanelGeometry.placement(width: 380, screenMinY: 0, visibleMinY: 0, visibleMaxX: 3440,
                                             visibleHeight: 1409)
    return [
        Outcome(name: "side panel top gap equals the Dock gap",
                failure: topGap == 81 && bottomGap == 81 ? nil : "top \(topGap), bottom \(bottomGap)"),
        Outcome(name: "side panel without a Dock gap fills the visible height",
                failure: noDock == SidePanelGeometry.Placement(x: 3060, y: 0, height: 1409)
                    ? nil : "placement is \(noDock)"),
        Outcome(name: "side panel sits on the right edge at its width",
                failure: withDock.x == 3060 ? nil : "x is \(withDock.x)"),
    ]
}
