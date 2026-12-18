import AgenticCore

func screenChoiceChecks() -> [Outcome] {
    let leftScreen = ScreenArea(x: 0, y: 0, width: 1000, height: 800)
    let rightScreen = ScreenArea(x: 1000, y: 0, width: 1000, height: 800)
    func frame(_ id: Int, _ x: Int) -> WindowFrame {
        WindowFrame(windowID: id, bounds: WindowBounds(left: x, top: 100, right: x + 100, bottom: 200))
    }
    let onRight = [frame(1, 1100), frame(2, 1300)]
    let split = [frame(1, 100), frame(2, 1100), frame(3, 1300)]
    let both = ScreenReading(areas: [leftScreen, rightScreen], pointer: leftScreen)
    return [
        expectEqual("screen choice: the pointer choice is the screen under the pointer",
                    ScreenChoice.pointer.area(for: onRight, in: both), leftScreen),
        expectEqual("screen choice: the pointer choice is nil when no screen is under the pointer",
                    ScreenChoice.pointer.area(for: onRight, in: ScreenReading(areas: [leftScreen], pointer: nil)), nil),
        expectEqual("screen choice: the most-windows choice is the screen holding most window centers",
                    ScreenChoice.mostWindows.area(for: onRight, in: both), rightScreen),
        expectEqual("screen choice: a window split evenly keeps the first screen listed",
                    ScreenChoice.mostWindows.area(for: [frame(1, 100), frame(2, 1100)], in: both), leftScreen),
        expectEqual("screen choice: the most-windows choice counts the majority of three",
                    ScreenChoice.mostWindows.area(for: split, in: both), rightScreen),
        expectEqual("screen choice: no screens gives no area",
                    ScreenChoice.mostWindows.area(for: onRight, in: ScreenReading(areas: [], pointer: nil)), nil),
    ]
}
