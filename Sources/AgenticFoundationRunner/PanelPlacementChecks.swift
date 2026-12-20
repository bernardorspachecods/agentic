import AgenticCore
import CoreGraphics
import Foundation

func panelPlacementChecks() -> [Outcome] {
    let area = CGRect(x: 0, y: 0, width: 1000, height: 800)
    let opened = PanelPlacement.centered(CGSize(width: 200, height: 100), in: area)
    let anchor = PanelPlacement.topCenter(opened)
    let dragged = opened.offsetBy(dx: 150, dy: 120)
    let grown = PanelPlacement.resized(dragged, to: CGSize(width: 200, height: 300), in: area)
    let low = PanelPlacement.resized(CGRect(x: 0, y: 10, width: 200, height: 100),
                                     to: CGSize(width: 200, height: 300), in: area)
    let size = CGSize(width: 200, height: 300)
    func handle(_ y: CGFloat) -> Bool { PanelPlacement.isInHandle(CGPoint(x: 100, y: y), of: size, height: 48) }

    return [
        expectEqual("panel placement: the top strip is the drag handle", [handle(299), handle(252)], [true, true]),
        expectEqual("panel placement: below the strip is not the handle", handle(251), false),
        expectEqual("panel placement: a panel opens centered", opened, CGRect(x: 400, y: 350, width: 200, height: 100)),
        expectEqual("panel placement: an unmoved panel is not moved", PanelPlacement.isMoved(opened, from: anchor), false),
        expectEqual("panel placement: a new opening is not moved", PanelPlacement.isMoved(dragged, from: nil), false),
        expectEqual("panel placement: a dragged panel is moved", PanelPlacement.isMoved(dragged, from: anchor), true),
        expectEqual("panel placement: a moved panel keeps its top center",
                    PanelPlacement.topCenter(grown), PanelPlacement.topCenter(dragged)),
        expectEqual("panel placement: a moved panel does not grow below the screen", low.minY, 0),
    ]
}
