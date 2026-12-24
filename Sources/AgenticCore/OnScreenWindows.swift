public enum OnScreenWindows {
    private static let smallestWidth = 200
    private static let smallestHeight = 100

    public static func bounds(onScreen windowIDs: Set<Int>, real: [Int: WindowBounds]) -> [Int: WindowBounds] {
        real.filter { id, bounds in
            windowIDs.contains(id) && bounds.width >= smallestWidth && bounds.height >= smallestHeight
        }
    }
}
