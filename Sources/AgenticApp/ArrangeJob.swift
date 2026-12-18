import AgenticCore

struct ArrangeRequest: Sendable {
    let grid: WindowGrid
    let repoFolders: [String]
    let screen: ScreenChoice
}

struct SwapRequest: Sendable {
    let windowID: Int
    let before: [Int: WindowBounds]
    let point: (x: Int, y: Int)
    let area: ScreenArea
    let grid: WindowGrid
    let repoFolders: [String]
}

enum ArrangeJob: Sendable {
    case arrange(ArrangeRequest)
    case swap(SwapRequest)
}
