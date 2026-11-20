import Foundation
import AgenticCore

/// `BoardDropTarget.at`: the target under a point. A point inside a frame hits it, the far edges are outside,
/// the trash zone wins over a column it overlaps, and no frames hit nothing.
func boardDropTargetChecks() -> [Outcome] {
    let todo = BoardDropTarget.Frame(x: 0, y: 0, width: 100, height: 200)
    let working = BoardDropTarget.Frame(x: 110, y: 0, width: 100, height: 200)
    let trash = BoardDropTarget.Frame(x: 0, y: 210, width: 210, height: 40)
    let frames: [(target: BoardDropTarget, frame: BoardDropTarget.Frame)] = [
        (.column(.todo), todo), (.column(.working), working), (.trash, trash),
    ]
    let overlapping: [(target: BoardDropTarget, frame: BoardDropTarget.Frame)] = [
        (.column(.toMerge), BoardDropTarget.Frame(x: 0, y: 0, width: 100, height: 250)), (.trash, trash),
    ]
    return [
        expectEqual("board drop target: inside a column hits it", BoardDropTarget.at(x: 50, y: 50, in: frames), .column(.todo)),
        expectEqual("board drop target: inside the other column hits it", BoardDropTarget.at(x: 150, y: 10, in: frames), .column(.working)),
        expectEqual("board drop target: inside the trash zone hits it", BoardDropTarget.at(x: 50, y: 220, in: frames), .trash),
        expectEqual("board drop target: the gap between columns hits nothing", BoardDropTarget.at(x: 105, y: 50, in: frames), nil),
        expectEqual("board drop target: outside every frame hits nothing", BoardDropTarget.at(x: 500, y: 500, in: frames), nil),
        expectEqual("board drop target: the minimum edge is inside", BoardDropTarget.at(x: 0, y: 0, in: frames), .column(.todo)),
        expectEqual("board drop target: the maximum edge is outside", BoardDropTarget.at(x: 100, y: 50, in: frames), nil),
        expectEqual("board drop target: the bottom edge is outside", BoardDropTarget.at(x: 50, y: 200, in: frames), nil),
        expectEqual("board drop target: the trash zone wins over an overlapping column",
                    BoardDropTarget.at(x: 50, y: 230, in: overlapping), .trash),
        expectEqual("board drop target: an overlapping column hits outside the trash zone",
                    BoardDropTarget.at(x: 50, y: 100, in: overlapping), .column(.toMerge)),
        expectEqual("board drop target: no frames hit nothing", BoardDropTarget.at(x: 50, y: 50, in: []), nil),
        expectEqual("board drop target: a zero-size frame hits nothing",
                    BoardDropTarget.at(x: 0, y: 0, in: [(.trash, BoardDropTarget.Frame(x: 0, y: 0, width: 0, height: 0))]), nil),
    ]
}
