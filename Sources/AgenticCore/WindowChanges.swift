import Foundation

public enum WindowChange: Sendable {
    case closed
    case moved
}

public struct WindowChanges: Sendable {
    private var settled: [Int: WindowBounds]?
    private var latest: [Int: WindowBounds] = [:]
    private var suspended = false

    public init() {}

    public mutating func observe(_ windows: [Int: WindowBounds], mouseDown: Bool) -> Set<WindowChange> {
        guard !suspended else {
            latest = windows
            return []
        }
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

    /// Ignores what happens while a drag is in progress. The baseline stays
    /// where it was before the drag, so a drop outside the grid is still seen.
    public mutating func suspend() {
        suspended = true
    }

    /// Ends a suspension. When the drop was handled by a swap in the grid, the
    /// windows after the swap become the new baseline, so the swap is not undone.
    public mutating func resume(swapped: Bool) {
        suspended = false
        if swapped { reset() }
    }
}
