import Foundation

public enum BoardDetail {
    public struct Fact: Equatable, Sendable {
        public let label: String
        public let value: String
    }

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
