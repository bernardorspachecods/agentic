import Foundation

public struct WindowChanges: Sendable {
    private var settled: [Int: WindowBounds]?
    private var latest: [Int: WindowBounds] = [:]

    public init() {}

    public mutating func closedOrMoved(_ windows: [Int: WindowBounds], mouseDown: Bool) -> Bool {
        guard let before = settled else {
            settled = windows
            latest = windows
            return false
        }
        let still = windows == latest
        latest = windows
        guard still, !mouseDown, windows != before else { return false }
        settled = windows
        return before.contains { windows[$0.key] != $0.value }
    }

    public mutating func reset() {
        settled = nil
    }
}
