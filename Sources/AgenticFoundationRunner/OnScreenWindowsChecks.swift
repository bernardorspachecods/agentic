import AgenticCore

func onScreenWindowsChecks() -> [Outcome] {
    let window = WindowBounds(left: 0, top: 31, right: 1146, bottom: 695)
    let atLimit = WindowBounds(left: 10, top: 20, right: 210, bottom: 120)
    let tooNarrow = WindowBounds(left: 10, top: 20, right: 209, bottom: 120)
    let tooShort = WindowBounds(left: 10, top: 20, right: 210, bottom: 119)

    return [
        expectEqual("on-screen windows: a window on screen without real bounds is left out",
                    OnScreenWindows.bounds(onScreen: [1, 2], real: [1: window]), [1: window]),
        expectEqual("on-screen windows: real bounds of a window that is not on screen are left out",
                    OnScreenWindows.bounds(onScreen: [1], real: [1: window, 2: window]), [1: window]),
        expectEqual("on-screen windows: a window narrower or shorter than the limit is left out",
                    OnScreenWindows.bounds(onScreen: [1, 2, 3], real: [1: window, 2: tooNarrow, 3: tooShort]),
                    [1: window]),
        expectEqual("on-screen windows: a window at the limit is kept",
                    OnScreenWindows.bounds(onScreen: [1], real: [1: atLimit]), [1: atLimit]),
    ]
}
