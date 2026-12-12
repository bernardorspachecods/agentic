import Foundation

public enum BoardNavigation {
    public enum Direction: Sendable, CaseIterable {
        case up, down
    }

    public static func next(from selected: String?, direction: Direction, ids: [String]) -> String? {
        guard let selected, let index = ids.firstIndex(of: selected) else { return ids.first }
        let target = direction == .up ? index - 1 : index + 1
        return ids.indices.contains(target) ? ids[target] : nil
    }
}
