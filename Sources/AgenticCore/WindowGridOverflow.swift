import Foundation

extension GridSpans {
    private static let recognizedFloatingLayers = 4

    var cellCount: Int { columns.count * rows.count }

    private var floatingPerLayer: Int { max(columns.count - 1, 1) }

    func slots(for windowCount: Int) -> [WindowBounds] {
        cells() + floatingSlots(count: max(windowCount - cellCount, 0))
    }

    func floatingIndex(of bounds: WindowBounds, windowCount: Int) -> Int? {
        let overflow = max(windowCount - cellCount, 1)
        let layers = max(layerCount(for: overflow), GridSpans.recognizedFloatingLayers)
        let cellDistance = cells().map { GridSpans.distance(bounds, $0) }.min() ?? 0
        let floatingDistance = floatingSlots(count: layers * floatingPerLayer)
            .map { GridSpans.distance(bounds, $0) }.min() ?? 0
        guard floatingDistance < cellDistance else { return nil }
        let current = floatingSlots(count: overflow).map { GridSpans.distance(bounds, $0) }
        return current.indices.min { current[$0] < current[$1] }
    }

    private func layerCount(for count: Int) -> Int {
        (count + floatingPerLayer - 1) / floatingPerLayer
    }

    private func floatingSlots(count: Int) -> [WindowBounds] {
        let layers = layerCount(for: count)
        let areaRight = columns[columns.count - 1].end
        let areaBottom = rows[rows.count - 1].end
        let areaLeft = columns[0].start
        let areaTop = rows[0].start
        let width = columns[0].end - areaLeft
        let height = rows[0].end - areaTop
        return (0..<count).map { index in
            let seam = index % floatingPerLayer
            let centerX = columns.count > 1
                ? (columns[seam].end + columns[seam + 1].start) / 2
                : (areaLeft + areaRight) / 2
            let centerY = areaTop + (areaBottom - areaTop) * (index / floatingPerLayer + 1) / (layers + 1)
            let left = min(max(centerX - width / 2, areaLeft), areaRight - width)
            let top = min(max(centerY - height / 2, areaTop), areaBottom - height)
            return WindowBounds(left: left, top: top, right: left + width, bottom: top + height)
        }
    }

    private static func distance(_ lhs: WindowBounds, _ rhs: WindowBounds) -> Int {
        let x = lhs.left + lhs.right - rhs.left - rhs.right
        let y = lhs.top + lhs.bottom - rhs.top - rhs.bottom
        return x * x + y * y
    }
}
