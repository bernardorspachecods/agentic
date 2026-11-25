import Foundation

/// The facts the card's detail view lists beside the full text. Pure: it names what each kind of item shows.
public enum BoardDetail {
    /// One labeled fact of the detail view, shown as its label and its value.
    public struct Fact: Equatable, Sendable {
        public let label: String
        public let value: String
    }

    /// The facts of an item: a backlog entry shows the file it comes from; a task shows its status and, when it
    /// has one, its source.
    public static func facts(for item: BoardItem) -> [Fact] {
        switch item {
        case .backlog(_, let entry):
            return [Fact(label: "Source", value: "Backlog, \(entry.file)")]
        case .task(let task):
            var facts = [Fact(label: "Status", value: statusName(task.status))]
            if let source = task.source, !source.isEmpty {
                facts.append(Fact(label: "Source", value: source))
            }
            return facts
        }
    }

    /// The name of a task's status, as the board's columns and the detail view write it.
    public static func statusName(_ status: BkfStatus) -> String {
        switch status {
        case .todo: "To-do"
        case .working: "Working"
        case .toMerge: "To be merged"
        case .review: "Review"
        case .failed: "Failed"
        case .done: "Done"
        case .ended: "Ended"
        }
    }
}
