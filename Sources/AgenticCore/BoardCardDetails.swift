import Foundation

/// What a stored task's card shows beyond its title, decided from the task and the listing it came
/// from. Pure: the views only display these values, and the runner checks them.
public struct BoardCardDetails: Equatable, Sendable {
    /// The kind of a task that is not a plain `task`; nil for a plain task.
    public let kind: BkfKind?
    /// The reason the task needs attention, with its `since` and note, when it does.
    public let attention: BkfAttention?
    /// The title of the parent task, when the parent is in the listing; nil otherwise.
    public let partOf: String?
    /// How many tasks of the listing name this task as their parent.
    public let childCount: Int
    /// The note of a task to be merged or failed, when set.
    public let note: String?
    /// The exit code of a failed task, when `bkf` recorded one.
    public let exit: Int?

    /// The details of `task`. `tasks` is the whole listing, not the filtered board: a parent in another
    /// repo still names its title, and every child counts.
    public static func build(for task: BkfTask, in tasks: [BkfTask]) -> BoardCardDetails {
        let parent = task.parent.flatMap { id in tasks.first { $0.id == id } }
        let failed = task.status == .failed
        return BoardCardDetails(
            kind: task.kind == .task ? nil : task.kind,
            attention: task.attention,
            partOf: parent?.title,
            childCount: tasks.filter { $0.parent == task.id }.count,
            note: task.status == .review || failed ? task.note : nil,
            exit: failed ? task.exit : nil
        )
    }
}
