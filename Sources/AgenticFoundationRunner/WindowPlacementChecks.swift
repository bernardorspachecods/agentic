import AgenticCore

/// `ScreenArea`, `WindowPlacement` and its storage form: the AppKit conversion, every anchor, the
/// custom point inside and outside the screen, a window larger than the screen, a secondary screen
/// with negative coordinates, and the stored names.
func windowPlacementChecks() -> [Outcome] {
    let area = ScreenArea(x: 0, y: 0, width: 1000, height: 800)
    func bounds(_ placement: WindowPlacement, _ width: Int = 200, _ height: Int = 100,
                in area: ScreenArea = area) -> WindowBounds? {
        placement.bounds(windowWidth: width, windowHeight: height, in: area)
    }
    func expectBounds(_ name: String, _ placement: WindowPlacement, _ expected: WindowBounds,
                      _ width: Int = 200, _ height: Int = 100, in area: ScreenArea = area) -> Outcome {
        expectEqual(name, bounds(placement, width, height, in: area), expected)
    }
    var outcomes: [Outcome] = [
        // Screen area: the AppKit conversion
        expectEqual("window placement: primary screen with menu bar and Dock",
                    ScreenArea.fromAppKit(visibleFrame: (0, 70, 1512, 875), primaryScreenHeight: 982),
                    ScreenArea(x: 0, y: 37, width: 1512, height: 875)),
        expectEqual("window placement: screen to the right of the primary",
                    ScreenArea.fromAppKit(visibleFrame: (1512, 0, 1920, 1080), primaryScreenHeight: 982),
                    ScreenArea(x: 1512, y: -98, width: 1920, height: 1080)),
        expectEqual("window placement: screen above the primary has negative y",
                    ScreenArea.fromAppKit(visibleFrame: (0, 982, 1920, 1000), primaryScreenHeight: 982),
                    ScreenArea(x: 0, y: -1000, width: 1920, height: 1000)),
        expectEqual("window placement: screen to the left has negative x",
                    ScreenArea.fromAppKit(visibleFrame: (-1920, 0, 1920, 1080), primaryScreenHeight: 982),
                    ScreenArea(x: -1920, y: -98, width: 1920, height: 1080)),
        // Anchors on a 1000 x 800 area with a 200 x 100 window
        expectBounds("window placement: top left anchor", .anchor(.topLeft), WindowBounds(left: 24, top: 24, right: 224, bottom: 124)),
        expectBounds("window placement: top right anchor", .anchor(.topRight), WindowBounds(left: 776, top: 24, right: 976, bottom: 124)),
        expectBounds("window placement: bottom left anchor", .anchor(.bottomLeft), WindowBounds(left: 24, top: 676, right: 224, bottom: 776)),
        expectBounds("window placement: bottom right anchor", .anchor(.bottomRight), WindowBounds(left: 776, top: 676, right: 976, bottom: 776)),
        expectBounds("window placement: center anchor", .anchor(.center), WindowBounds(left: 400, top: 350, right: 600, bottom: 450)),
        // Custom: inside, and clamped on each side
        expectBounds("window placement: custom inside the screen", .custom(x: 100, y: 50), WindowBounds(left: 100, top: 50, right: 300, bottom: 150)),
        expectBounds("window placement: custom past the right and bottom is clamped", .custom(x: 5000, y: 5000), WindowBounds(left: 800, top: 700, right: 1000, bottom: 800)),
        expectBounds("window placement: custom before the left and top is clamped", .custom(x: -50, y: -50), WindowBounds(left: 0, top: 0, right: 200, bottom: 100)),
        // A window larger than the screen goes to the top-left corner
        expectBounds("window placement: larger window centered goes to top left", .anchor(.center), WindowBounds(left: 0, top: 0, right: 1200, bottom: 900), 1200, 900),
        expectBounds("window placement: larger window at bottom right goes to top left", .anchor(.bottomRight), WindowBounds(left: 0, top: 0, right: 1200, bottom: 900), 1200, 900),
        // Secondary screen with negative coordinates
        expectBounds("window placement: anchor on a screen with negative origin",
                     .anchor(.topLeft), WindowBounds(left: -1896, top: -74, right: -1596, bottom: 126), 300, 200,
                     in: ScreenArea(x: -1920, y: -98, width: 1920, height: 1080)),
        expectBounds("window placement: custom on a screen with negative origin",
                     .custom(x: 10, y: 10), WindowBounds(left: -1910, top: -88, right: -1610, bottom: 112), 300, 200,
                     in: ScreenArea(x: -1920, y: -98, width: 1920, height: 1080)),
        expectEqual("window placement: system gives no bounds", bounds(.system), nil),
        // The result always keeps the window's size
        expectEqual("window placement: the bounds keep the window's width",
                    bounds(.custom(x: 9000, y: 9000), 330, 210)?.width, 330),
        expectEqual("window placement: the bounds keep the window's height",
                    bounds(.custom(x: 9000, y: 9000), 330, 210)?.height, 210),
    ]
    // Storage: round trip of each case
    let placements: [WindowPlacement] = [.system] + WindowPlacement.Anchor.allCases.map { .anchor($0) }
        + [.custom(x: 5, y: 7)]
    for placement in placements {
        let restored = WindowPlacement(storage: placement.storageValue,
                                       customX: placement.customXForCheck, customY: placement.customYForCheck)
        outcomes.append(expectEqual("window placement storage: round trip of \(placement.storageValue)", restored, placement))
    }
    outcomes += [
        expectEqual("window placement storage: names are the stable ones",
                    placements.map(\.storageValue),
                    ["system", "topLeft", "topRight", "center", "bottomLeft", "bottomRight", "custom"]),
        expectEqual("window placement storage: unknown name gives system",
                    WindowPlacement(storage: "bogus", customX: 1, customY: 1), .system),
        expectEqual("window placement storage: missing name gives system",
                    WindowPlacement(storage: nil, customX: 1, customY: 1), .system),
        expectEqual("window placement storage: custom with a missing value uses 0",
                    WindowPlacement(storage: "custom", customX: nil, customY: nil), .custom(x: 0, y: 0)),
        expectEqual("window placement storage: custom out of range is clamped to 0...20000",
                    WindowPlacement(storage: "custom", customX: -5, customY: 99999), .custom(x: 0, y: 20000)),
        expectEqual("window placement storage: custom range is 0...20000",
                    [WindowPlacement.customRange.lowerBound, WindowPlacement.customRange.upperBound], [0, 20000]),
        expectEqual("window placement: margin is 24", WindowPlacement.margin, 24),
    ]
    return outcomes
}

private extension WindowPlacement {
    var customXForCheck: Int? {
        if case .custom(let x, _) = self { return x }
        return nil
    }

    var customYForCheck: Int? {
        if case .custom(_, let y) = self { return y }
        return nil
    }
}
