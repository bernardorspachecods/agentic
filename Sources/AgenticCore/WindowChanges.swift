import Foundation

public enum WindowChange: Sendable {
    case closed
    case moved
}

public struct WindowChanges: Sendable {
    private var settled: [Int: WindowBounds]?
    private var latest: [Int: WindowBounds] = [:]

    public init() {}

    public mutating func observe(_ windows: [Int: WindowBounds], mouseDown: Bool) -> Set<WindowChange> {
        guard let before = settled else {
            settled = windows
            latest = windows
            return []
        }
        let still = windows == latest
        latest = windows
        guard still, !mouseDown, windows != before else { return [] }
        settled = windows
        return Set(before.compactMap { id, bounds in
            guard let now = windows[id] else { return .closed }
            return now == bounds ? nil : .moved
        })
    }

    public mutating func reset() {
        settled = nil
    }
}
