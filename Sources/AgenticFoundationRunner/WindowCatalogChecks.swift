import AgenticCore
import Foundation

func windowCatalogChecks() -> [Outcome] {
    let t0 = Date(timeIntervalSince1970: 1_000)
    let left = WindowBounds(left: 0, top: 25, right: 500, bottom: 500)
    let right = WindowBounds(left: 500, top: 25, right: 1000, bottom: 500)
    let tmux = WindowLookup(windowID: 1, kind: .tmux(path: "/Users/x/agentic"))
    let other = WindowLookup(windowID: 2, kind: .other)
    let tmuxFrame = WindowFrame(windowID: 1, bounds: left, path: "/Users/x/agentic")

    var catalog = WindowCatalog()
    let unknown = catalog.read([1: left, 2: right], at: t0)
    catalog.merge([tmux, other], at: t0)
    let known = catalog.read([1: left, 2: right], at: t0)
    let laterTmux = catalog.read([1: left], at: t0.addingTimeInterval(3600))
    let moved = catalog.read([1: right, 2: right], at: t0.addingTimeInterval(3600))

    var gone = WindowCatalog()
    gone.merge([tmux], at: t0)
    _ = gone.read([2: right], at: t0)
    let back = gone.read([1: left, 2: right], at: t0)

    var fresh = WindowCatalog()
    _ = fresh.read([2: right], at: t0)
    fresh.merge([other], at: t0.addingTimeInterval(1))
    let firstSeen3sAgo = fresh.read([2: right], at: t0.addingTimeInterval(3))

    var old = WindowCatalog()
    _ = old.read([2: right], at: t0)
    old.merge([other], at: t0)
    let firstSeen30sAgo = old.read([2: right], at: t0.addingTimeInterval(30))

    var boundary = WindowCatalog()
    _ = boundary.read([2: right], at: t0)
    boundary.merge([other], at: t0)
    let atBoundary = boundary.read([2: right], at: t0.addingTimeInterval(10))
    let justBefore = boundary.read([2: right], at: t0.addingTimeInterval(9.5))

    var mergeLate = WindowCatalog()
    _ = mergeLate.read([2: right], at: t0)
    mergeLate.merge([other], at: t0.addingTimeInterval(9.5))
    let afterLateMerge = mergeLate.read([2: right], at: t0.addingTimeInterval(10.5))

    var recheckNoTmux = WindowCatalog()
    _ = recheckNoTmux.read([2: right], at: t0)
    recheckNoTmux.merge([other], at: t0.addingTimeInterval(5))
    let afterRecheck = recheckNoTmux.read([2: right], at: t0.addingTimeInterval(11))

    var vanished = WindowCatalog()
    vanished.merge([other], at: t0)
    _ = vanished.read([:], at: t0.addingTimeInterval(1))
    let reappeared = vanished.read([2: right], at: t0.addingTimeInterval(20))

    var turned = WindowCatalog()
    turned.merge([other], at: t0)
    turned.merge([tmux], at: t0.addingTimeInterval(10))
    let becameTmux = turned.read([1: left], at: t0.addingTimeInterval(11))

    var lateLookup = WindowCatalog()
    lateLookup.merge([WindowLookup(windowID: 9, kind: .tmux(path: "/x")),
                      WindowLookup(windowID: 3, kind: .tmux(path: "/y"))], at: t0)
    _ = lateLookup.read([1: left], at: t0)
    let nowShowing = lateLookup.read([9: left, 3: right], at: t0)

    var tmuxOrder = WindowCatalog()
    tmuxOrder.merge([WindowLookup(windowID: 9, kind: .tmux(path: "/x")),
                     WindowLookup(windowID: 3, kind: .tmux(path: "/y"))], at: t0)
    let ordered = tmuxOrder.read([9: left, 3: right], at: t0)

    return [
        expectEqual("window catalog: unknown windows need a lookup and are not tmux",
                    unknown, WindowCatalog.Reading(tmuxWindows: [], needsLookup: [1, 2])),
        expectEqual("window catalog: a known tmux window comes with its path and CG bounds; a not-tmux window still inside its first 10 seconds is looked up",
                    known, WindowCatalog.Reading(tmuxWindows: [tmuxFrame], needsLookup: [2])),
        expectEqual("window catalog: a tmux window keeps its path however long it stays on screen",
                    laterTmux, WindowCatalog.Reading(tmuxWindows: [tmuxFrame], needsLookup: [])),
        expectEqual("window catalog: a tmux window takes its bounds from the current CG frame",
                    moved.tmuxWindows, [WindowFrame(windowID: 1, bounds: right, path: "/Users/x/agentic")]),
        expectEqual("window catalog: a tmux window that left the screen is dropped and looked up again",
                    back, WindowCatalog.Reading(tmuxWindows: [], needsLookup: [1, 2])),
        expectEqual("window catalog: a not-tmux window first seen 3 seconds ago, checked 1 second ago, is rechecked",
                    firstSeen3sAgo.needsLookup, [2]),
        expectEqual("window catalog: a not-tmux window first seen 30 seconds ago is not looked up again",
                    firstSeen30sAgo.needsLookup, []),
        expectEqual("window catalog: a not-tmux window is rechecked until 10 seconds after it was first seen",
                    justBefore.needsLookup, [2]),
        expectEqual("window catalog: a not-tmux window is not rechecked at 10 seconds after it was first seen",
                    atBoundary.needsLookup, []),
        expectEqual("window catalog: a late lookup does not reset when the window was first seen",
                    afterLateMerge.needsLookup, []),
        expectEqual("window catalog: a recheck that finds no tmux does not restart the window",
                    afterRecheck.needsLookup, []),
        expectEqual("window catalog: a not-tmux window that left the screen is seen as new when it returns",
                    reappeared.needsLookup, [2]),
        expectEqual("window catalog: a window that became tmux later is reported with its path",
                    becameTmux.tmuxWindows, [WindowFrame(windowID: 1, bounds: left, path: "/Users/x/agentic")]),
        expectEqual("window catalog: a lookup kept only while its window is on screen; looked up again when it shows",
                    nowShowing, WindowCatalog.Reading(tmuxWindows: [], needsLookup: [3, 9])),
        expectEqual("window catalog: tmux frames come out in window id order",
                    ordered.tmuxWindows.map(\.windowID), [3, 9]),
    ]
}
