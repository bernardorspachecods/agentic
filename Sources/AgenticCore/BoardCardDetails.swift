import Foundation

public struct UnitSummary: Equatable, Sendable {
    public let running: Int
    public let review: Int
    public let toMerge: Int
    public let failed: Int

    public var line: String {
        var parts: [String] = []
        if running > 0 { parts.append("\(running) running") }
        if review > 0 { parts.append("\(review) in review") }
        if toMerge > 0 { parts.append("\(toMerge) to be merged") }
        if failed > 0 { parts.append("\(failed) failed") }
        return "Units: " + parts.joined(separator: ", ")
    }
}

public struct BoardCardDetails: Equatable, Sendable {
    public let kind: BkfKind?
    public let attention: BkfAttention?
    public let partOf: String?
    public let childCount: Int
    public let units: UnitSummary?
    public let note: String?
    public let exit: Int?
    public let queue: MergeStanding?

    public static func shown(_ details: BoardCardDetails?, in column: BoardColumnKind) -> BoardCardDetails? {
        guard let details else { return nil }
        let showsAttention = details.attention?.reason == .mergeFailed
        let hidesUnits = column == .working
        return BoardCardDetails(
            kind: details.kind,
            attention: showsAttention ? details.attention : nil,
            partOf: details.partOf,
            childCount: details.childCount,
            units: hidesUnits ? nil : details.units,
            note: details.note,
            exit: details.exit,
            queue: details.queue
        )
    }

    public static func build(for task: BkfTask, in tasks: [BkfTask], queue: MergeStanding? = nil) -> BoardCardDetails {
        let parent = task.parent.flatMap { id in tasks.first { $0.id == id } }
        let failed = task.status == .failed
        var childCount = 0
        var runningUnits = 0
        var reviewUnits = 0
        var mergeUnits = 0
        var failedUnits = 0
        for child in tasks where child.parent == task.id {
            guard child.kind == .unit else {
                childCount += 1
                continue
            }
            switch child.status {
            case .todo, .working: runningUnits += 1
            case .review: reviewUnits += 1
            case .toMerge: mergeUnits += 1
            case .failed: failedUnits += 1
            case .done, .ended: break
            }
        }
        let units = runningUnits + reviewUnits + mergeUnits + failedUnits > 0
            ? UnitSummary(running: runningUnits, review: reviewUnits, toMerge: mergeUnits, failed: failedUnits)
            : nil
        return BoardCardDetails(
            kind: task.kind == .task ? nil : task.kind,
            attention: task.attention,
            partOf: parent?.title,
            childCount: childCount,
            units: units,
            note: task.status == .review || failed ? task.note : nil,
            exit: failed ? task.exit : nil,
            queue: queue
        )
    }
}
