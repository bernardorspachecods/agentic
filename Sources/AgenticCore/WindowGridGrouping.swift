import Foundation

public enum RepoFolder {
    public static func key(for path: String, folders: [String]) -> String? {
        let parts = components(path)
        guard !parts.isEmpty else { return nil }
        let owner = folders.map(components)
            .filter { !$0.isEmpty && parts.starts(with: $0) }
            .max { $0.count < $1.count }
        if let owner { return join(owner) }
        if let worktree = worktreeStart(parts) { return join(Array(parts[..<worktree])) }
        return join(parts)
    }

    private static func components(_ path: String) -> [String] {
        path.split(separator: "/").map(String.init)
    }

    private static func worktreeStart(_ parts: [String]) -> Int? {
        parts.indices.first { index in
            index + 2 < parts.count && parts[index] == ".claude" && parts[index + 1] == "worktrees"
        }
    }

    private static func join(_ parts: [String]) -> String {
        "/" + parts.joined(separator: "/")
    }
}

extension WindowGrid {
    public func assignWindows(_ windows: [WindowFrame], in area: ScreenArea, repoFolders: [String]) -> [WindowAssignment] {
        guard groupByRepo, !windows.isEmpty else { return assign(windows: windows, in: area) }
        let spans = gridSpans(in: area)
        let slots = spans.slots(for: windows.count)
        return GroupedLayout(windows: windows, spans: spans, columns: columns, rows: rows, repoFolders: repoFolders)
            .bestPlacements()
            .map { placement in
                let slot = placement.column * rows + placement.row
                let floats = slot >= spans.cellCount
                return WindowAssignment(
                    windowID: placement.windowID,
                    bounds: slots[floats ? slot : placement.row * columns + placement.column],
                    floats: floats
                )
            }
            .sorted { $0.windowID < $1.windowID }
    }
}

struct GroupedWindow {
    let frame: WindowFrame
    let column: Int
    let row: Int
}

struct RepoGroup {
    let key: String
    let windows: [GroupedWindow]
}

struct Placement {
    let windowID: Int
    let column: Int
    let row: Int
}

enum LayoutItem {
    case group(RepoGroup)
    case gap
}

struct GroupedLayout {
    let columns: Int
    let rows: Int
    let groups: [RepoGroup]
    let current: [Int: (column: Int, row: Int)]

    init(windows: [WindowFrame], spans: GridSpans, columns: Int, rows: Int, repoFolders: [String]) {
        var current: [Int: (column: Int, row: Int)] = [:]
        var keyed: [String: [GroupedWindow]] = [:]
        for frame in windows {
            let position = spans.floatingIndex(of: frame.bounds, windowCount: windows.count)
                .map { (column: (spans.cellCount + $0) / rows, row: (spans.cellCount + $0) % rows) }
                ?? spans.position(of: frame.bounds)
            current[frame.windowID] = position
            let key = GroupedLayout.groupKey(for: frame, folders: repoFolders)
            keyed[key, default: []].append(GroupedWindow(frame: frame, column: position.column, row: position.row))
        }
        self.columns = columns
        self.rows = rows
        self.current = current
        self.groups = keyed
            .map { RepoGroup(key: $0.key, windows: $0.value.sorted(by: GroupedLayout.isBefore)) }
            .sorted { $0.key < $1.key }
    }

    func bestPlacements() -> [Placement] {
        let needed = groups.reduce(0) { $0 + columnsNeeded($1) }
        let separate = needed <= columns
        var best: [Placement] = []
        var bestScore = (-1, -1)
        for order in candidateOrders(separate: separate, freeColumns: columns - needed) {
            let candidate = placements(for: order, separate: separate)
            let candidateScore = score(candidate)
            if candidateScore > bestScore {
                best = candidate
                bestScore = candidateScore
            }
        }
        return best
    }

    static func permutations<T>(_ items: [T]) -> [[T]] {
        guard items.count > 1 else { return [items] }
        return items.indices.flatMap { index -> [[T]] in
            var rest = items
            let head = rest.remove(at: index)
            return permutations(rest).map { [head] + $0 }
        }
    }

    private static func groupKey(for frame: WindowFrame, folders: [String]) -> String {
        RepoFolder.key(for: frame.path, folders: folders).map { "repo:" + $0 } ?? "window:\(frame.windowID)"
    }

    private static func isBefore(_ lhs: GroupedWindow, _ rhs: GroupedWindow) -> Bool {
        if lhs.column != rhs.column { return lhs.column < rhs.column }
        if lhs.row != rhs.row { return lhs.row < rhs.row }
        return lhs.frame.windowID < rhs.frame.windowID
    }

    private func columnsNeeded(_ group: RepoGroup) -> Int {
        (group.windows.count + rows - 1) / rows
    }

    private func firstCell(_ group: RepoGroup) -> Int {
        group.windows.map { $0.column * rows + $0.row }.min() ?? 0
    }

    private func candidateOrders(separate: Bool, freeColumns: Int) -> [[LayoutItem]] {
        if separate {
            let items = groups.map { LayoutItem.group($0) } + Array(repeating: LayoutItem.gap, count: freeColumns)
            return GroupedLayout.permutations(items)
        }
        if groups.count <= 7 {
            return GroupedLayout.permutations(groups.map { LayoutItem.group($0) })
        }
        let ordered = groups.sorted { (firstCell($0), $0.key) < (firstCell($1), $1.key) }
        return [ordered.map { LayoutItem.group($0) }]
    }

    private func placements(for order: [LayoutItem], separate: Bool) -> [Placement] {
        var result: [Placement] = []
        var cursor = 0
        for item in order {
            switch item {
            case .gap:
                cursor += 1
            case .group(let group):
                let count = group.windows.count
                let slots = separate
                    ? (0..<count).map { cursor * rows + $0 }
                    : (0..<count).map { cursor + $0 }
                cursor += separate ? columnsNeeded(group) : count
                result += place(group, slots: slots)
            }
        }
        return result
    }

    private func place(_ group: RepoGroup, slots: [Int]) -> [Placement] {
        var free = slots
        var assigned = [Int](repeating: -1, count: group.windows.count)
        for (index, window) in group.windows.enumerated() {
            if let match = free.firstIndex(of: window.column * rows + window.row) {
                assigned[index] = free.remove(at: match)
            }
        }
        for index in assigned.indices where assigned[index] < 0 {
            assigned[index] = free.removeFirst()
        }
        return group.windows.enumerated().map { index, window in
            Placement(windowID: window.frame.windowID, column: assigned[index] / rows, row: assigned[index] % rows)
        }
    }

    private func score(_ placements: [Placement]) -> (Int, Int) {
        var sameColumn = 0
        var sameCell = 0
        for placement in placements {
            guard let now = current[placement.windowID] else { continue }
            if placement.column == now.column { sameColumn += 1 }
            if placement.column == now.column && placement.row == now.row { sameCell += 1 }
        }
        return (sameColumn, sameCell)
    }
}
