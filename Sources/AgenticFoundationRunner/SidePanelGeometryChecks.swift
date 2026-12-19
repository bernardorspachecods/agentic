import Foundation
import AgenticCore

func sidePanelGeometryChecks() -> [Outcome] {
    let dockHeight = 81.0
    let menuBarHeight = 31.0
    let screenHeight = 1440.0
    let withDock = SidePanelGeometry.placement(width: 380, screenMinY: 0, visibleMinY: dockHeight, visibleMaxX: 3440,
                                               visibleHeight: screenHeight - dockHeight - menuBarHeight)
    let topGap = (screenHeight - menuBarHeight) - (withDock.y + withDock.height)
    let bottomGap = withDock.y - 0
    let noDock = SidePanelGeometry.placement(width: 380, screenMinY: 0, visibleMinY: 0, visibleMaxX: 3440,
                                             visibleHeight: screenHeight - menuBarHeight)
    return [
        Outcome(name: "side panel top gap equals the Dock gap",
                failure: topGap == dockHeight && bottomGap == dockHeight ? nil : "top \(topGap), bottom \(bottomGap)"),
        Outcome(name: "side panel without a Dock gap fills the visible height",
                failure: noDock == SidePanelGeometry.Placement(x: 3060, y: 0, height: screenHeight - menuBarHeight)
                    ? nil : "placement is \(noDock)"),
        Outcome(name: "side panel sits on the right edge at its width",
                failure: withDock.x == 3060 ? nil : "x is \(withDock.x)"),
    ]
}
