import AgenticCore

struct ArrangeRequest: Sendable {
    let grid: WindowGrid
    let screen: ScreenChoice
    var newWindows: Set<Int> = []
}

struct SwapRequest: Sendable {
    let windowID: Int
    let before: [Int: WindowBounds]
    let point: (x: Int, y: Int)
    let area: ScreenArea
    let grid: WindowGrid
}

enum ArrangeJob: Sendable {
    case arrange(ArrangeRequest)
    case swap(SwapRequest)
}
