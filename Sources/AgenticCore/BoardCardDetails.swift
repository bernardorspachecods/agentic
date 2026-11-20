import Foundation

/// The unfinished unit children of a task, grouped by status.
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

/// What a stored task's card shows beyond its title, decided from the task and the listing it came
/// from. Pure: the views only display these values, and the runner checks them.
public struct BoardCardDetails: Equatable, Sendable {
    /// The kind of a task that is not a plain `task`; nil for a plain task.
    public let kind: BkfKind?
    /// The reason the task needs attention, with its `since` and note, when it does.
    public let attention: BkfAttention?
    /// The title of the parent task, when the parent is in the listing; nil otherwise.
    public let partOf: String?
    /// How many non-unit children name this task as their parent.
    public let childCount: Int
    /// The unfinished unit children in the listing, if any. A unit in To be merged counts apart from the others.
    public let units: UnitSummary?
    /// The note of a review or failed task, when set.
    public let note: String?
    /// The exit code of a failed task, when `bkf` recorded one.
    public let exit: Int?
    /// Where the task stands in the merge queue, for a task in To be merged; nil otherwise.
    public let queue: MergeStanding?

    /// The details a card shows in `column`, or nil when there are none. The column already says what a
    /// "Needs you" card with a prompt waits for, so that reason and its note are dropped there. The unit
    /// summary is dropped in "Working", where it adds nothing. Every other line is kept.
    public static func shown(_ details: BoardCardDetails?, in column: BoardColumnKind) -> BoardCardDetails? {
        guard let details else { return nil }
        let hidesPrompt = column == .needsYou && details.attention?.reason == .prompt
        let hidesUnits = column == .working
        return BoardCardDetails(
            kind: details.kind,
            attention: hidesPrompt ? nil : details.attention,
            partOf: details.partOf,
            childCount: details.childCount,
            units: hidesUnits ? nil : details.units,
            note: details.note,
            exit: details.exit,
            queue: details.queue
        )
    }

    /// The details of `task`, using parent and child relationships across the whole listing. `queue` is the
    /// task's standing in the merge queue, when `bkf merge status` lists it.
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
            case .done: break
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
